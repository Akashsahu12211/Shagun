package com.shagun.reservation;

import com.shagun.common.Paging;
import com.shagun.contribution.Contribution;
import com.shagun.contribution.ContributionRepository;
import com.shagun.event.Event;
import com.shagun.gift.Gift;
import java.time.Instant;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class MyGiftsService {
    public record MyGiftResponse(String kind, Long giftId, String giftTitle, String emoji, String imageUrl,
                                 String eventTitle, String registryCode, String hostName, LocalDate eventDate,
                                 Long amountInr, String message, Instant createdAt) {}

    private final ReservationRepository reservations;
    private final ContributionRepository contributions;

    public MyGiftsService(ReservationRepository reservations, ContributionRepository contributions) {
        this.reservations = reservations;
        this.contributions = contributions;
    }

    @Transactional(readOnly = true)
    public List<MyGiftResponse> list(long userId, int page, int size) {
        List<MyGiftResponse> out = new ArrayList<>();
        for (Reservation r : reservations.activeForUser(userId)) {
            Gift g = r.getGift();
            Event e = g.getEvent();
            out.add(new MyGiftResponse("RESERVED", g.getId(), g.getTitle(), g.getEmoji(), g.getImageUrl(), e.getTitle(),
                    e.getCode(), e.getHost().displayName(), e.getEventDate(), null, r.getMessage(), r.getCreatedAt()));
        }
        for (Contribution c : contributions.activeForUser(userId)) {
            Gift g = c.getGift();
            Event e = g.getEvent();
            out.add(new MyGiftResponse("PLEDGED", g.getId(), g.getTitle(), g.getEmoji(), g.getImageUrl(), e.getTitle(),
                    e.getCode(), e.getHost().displayName(), e.getEventDate(), c.getAmountInr(), c.getMessage(), c.getCreatedAt()));
        }
        out.sort(Comparator.comparing(MyGiftResponse::createdAt).reversed());
        return Paging.slice(out, page, size);
    }
}
