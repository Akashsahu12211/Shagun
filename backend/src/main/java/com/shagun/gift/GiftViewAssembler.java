package com.shagun.gift;

import com.shagun.contribution.ContributionRef;
import com.shagun.contribution.ContributionRepository;
import com.shagun.gift.GiftDtos.GiftResponse;
import com.shagun.reservation.ReservationRef;
import com.shagun.reservation.ReservationRepository;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.function.Function;
import java.util.stream.Collectors;
import org.springframework.stereotype.Component;

/** Builds guest/host facing gift views (status, funding progress, "mine" flags) with two queries per event. */
@Component
public class GiftViewAssembler {
    private final ReservationRepository reservations;
    private final ContributionRepository contributions;

    public GiftViewAssembler(ReservationRepository reservations, ContributionRepository contributions) {
        this.reservations = reservations;
        this.contributions = contributions;
    }

    public List<GiftResponse> forEvent(long eventId, List<Gift> gifts, Long viewerId) {
        Map<Long, List<ReservationRef>> res = reservations.activeRefsByEvent(eventId).stream()
                .collect(Collectors.groupingBy(ReservationRef::giftId));
        Map<Long, List<ContributionRef>> con = contributions.activeRefsByEvent(eventId).stream()
                .collect(Collectors.groupingBy(ContributionRef::giftId));
        return gifts.stream()
                .sorted(Comparator.comparing(Gift::getPriority).thenComparing(Gift::getId))
                .map(g -> build(g, res.getOrDefault(g.getId(), List.of()), con.getOrDefault(g.getId(), List.of()), viewerId))
                .toList();
    }

    public GiftResponse one(Gift gift, Long viewerId) {
        return build(gift, reservations.activeRefsByGift(gift.getId()), contributions.activeRefsByGift(gift.getId()), viewerId);
    }

    private GiftResponse build(Gift g, List<ReservationRef> res, List<ContributionRef> con, Long viewerId) {
        long pledged = con.stream().mapToLong(ContributionRef::amountInr).sum();
        boolean mine = viewerId != null && res.stream().anyMatch(r -> r.userId().equals(viewerId));
        Long myPledge = viewerId == null ? null : con.stream()
                .filter(c -> c.userId().equals(viewerId))
                .map(ContributionRef::amountInr)
                .reduce(Long::sum).orElse(null);
        return new GiftResponse(g.getId(), g.getTitle(), g.getCategory(), g.getPriority(), g.getPriceInr(),
                g.getQuantity(), g.getStoreName(), g.getProductUrl(), g.getImageUrl(), g.getEmoji(), g.getHostNote(),
                g.isAllowContributions() && g.getQuantity() == 1,
                GiftStatusCalculator.status(g.getQuantity(), g.getPriceInr(), res.size(), pledged),
                res.size(), pledged, con.size(), GiftStatusCalculator.fundedPercent(g.getPriceInr(), pledged),
                mine, myPledge, g.isReceived());
    }
}
