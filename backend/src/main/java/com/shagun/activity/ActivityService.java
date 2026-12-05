package com.shagun.activity;

import com.shagun.user.User;
import org.springframework.stereotype.Service;

@Service
public class ActivityService {
    private final ActivityRepository repo;

    public ActivityService(ActivityRepository repo) {
        this.repo = repo;
    }

    public void record(long eventId, User actor, ActivityType type, String giftTitle, Long amountInr) {
        repo.save(new Activity(eventId, actor.getId(), actor.displayName(), type, giftTitle, amountInr));
    }

    public static String describe(Activity a) {
        return switch (a.getType()) {
            case RESERVED -> a.getActorName() + " reserved " + a.getGiftTitle();
            case CONTRIBUTED -> a.getActorName() + " pledged ₹" + a.getAmountInr() + " for " + a.getGiftTitle();
            case RESERVATION_CANCELLED -> a.getActorName() + " cancelled their reservation of " + a.getGiftTitle();
            case CONTRIBUTION_CANCELLED -> a.getActorName() + " withdrew their pledge for " + a.getGiftTitle();
        };
    }
}
