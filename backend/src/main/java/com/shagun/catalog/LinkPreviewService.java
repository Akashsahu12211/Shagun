package com.shagun.catalog;

import com.shagun.common.ApiException;
import java.io.IOException;
import java.math.BigDecimal;
import java.net.InetAddress;
import java.net.URI;
import java.net.URISyntaxException;
import java.net.UnknownHostException;
import java.util.Locale;
import org.jsoup.Connection;
import org.jsoup.Jsoup;
import org.jsoup.nodes.Document;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;

/** Reads title / image / price from a product page (Open Graph tags). Guards against SSRF. */
@Service
public class LinkPreviewService {
    public record LinkPreview(String url, String title, String imageUrl, String storeName, Long priceInr) {}

    private static final int MAX_REDIRECTS = 3;
    private static final String UA = "Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 Chrome/124 Mobile Safari/537.36";

    public LinkPreview preview(String rawUrl) {
        URI uri = parse(rawUrl);
        try {
            Connection.Response response = null;
            for (int hop = 0; hop <= MAX_REDIRECTS; hop++) {
                assertPublicHost(uri);
                response = Jsoup.connect(uri.toString())
                        .userAgent(UA)
                        .timeout(6000)
                        .followRedirects(false)
                        .ignoreHttpErrors(true)
                        .maxBodySize(1_500_000)
                        .execute();
                int code = response.statusCode();
                String location = response.header("Location");
                if (code >= 300 && code < 400 && location != null) {
                    uri = parse(uri.resolve(location).toString());
                    continue;
                }
                break;
            }
            if (response == null || response.statusCode() >= 400) {
                throw unreadable();
            }
            Document doc = response.parse();
            String title = firstNonBlank(meta(doc, "og:title"), doc.title());
            String image = firstNonBlank(meta(doc, "og:image"), meta(doc, "twitter:image"));
            String price = firstNonBlank(meta(doc, "product:price:amount"), meta(doc, "og:price:amount"));
            if (title == null) {
                throw unreadable();
            }
            return new LinkPreview(uri.toString(), clip(title, 150), image, storeName(uri.getHost()), parsePrice(price));
        } catch (IOException e) {
            throw unreadable();
        }
    }

    private static ApiException unreadable() {
        return new ApiException(HttpStatus.UNPROCESSABLE_ENTITY, "LINK_UNREADABLE",
                "Couldn't read this link. You can add the item details manually.");
    }

    private static URI parse(String raw) {
        try {
            URI u = new URI(raw.trim());
            String scheme = u.getScheme() == null ? "" : u.getScheme().toLowerCase(Locale.ROOT);
            if ((!scheme.equals("http") && !scheme.equals("https")) || u.getHost() == null) {
                throw ApiException.badRequest("INVALID_URL", "Enter a valid http(s) product link");
            }
            return u;
        } catch (URISyntaxException e) {
            throw ApiException.badRequest("INVALID_URL", "Enter a valid http(s) product link");
        }
    }

    private static void assertPublicHost(URI uri) {
        try {
            for (InetAddress a : InetAddress.getAllByName(uri.getHost())) {
                if (a.isAnyLocalAddress() || a.isLoopbackAddress() || a.isLinkLocalAddress()
                        || a.isSiteLocalAddress() || a.isMulticastAddress()) {
                    throw ApiException.badRequest("INVALID_URL", "This link can't be used");
                }
            }
        } catch (UnknownHostException e) {
            throw unreadable();
        }
    }

    private static String meta(Document doc, String property) {
        var el = doc.selectFirst("meta[property=" + property + "], meta[name=" + property + "]");
        return el == null ? null : el.attr("content");
    }

    private static String firstNonBlank(String... values) {
        for (String v : values) {
            if (v != null && !v.isBlank()) {
                return v.trim();
            }
        }
        return null;
    }

    private static String clip(String s, int max) {
        return s.length() <= max ? s : s.substring(0, max - 1) + "…";
    }

    private static Long parsePrice(String raw) {
        if (raw == null || raw.isBlank()) {
            return null;
        }
        try {
            return new BigDecimal(raw.replace(",", "").trim()).longValue();
        } catch (NumberFormatException e) {
            return null;
        }
    }

    static String storeName(String host) {
        String h = host.toLowerCase(Locale.ROOT).replaceFirst("^www\\.", "");
        if (h.contains("amazon") || h.contains("amzn")) return "Amazon";
        if (h.contains("flipkart") || h.contains("fkrt")) return "Flipkart";
        if (h.contains("myntra")) return "Myntra";
        if (h.contains("firstcry")) return "FirstCry";
        if (h.contains("ajio")) return "Ajio";
        if (h.contains("croma")) return "Croma";
        if (h.contains("nykaa")) return "Nykaa";
        if (h.contains("meesho")) return "Meesho";
        return h;
    }
}
