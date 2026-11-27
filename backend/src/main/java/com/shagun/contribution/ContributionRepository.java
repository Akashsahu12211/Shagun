package com.shagun.contribution;

import java.util.List;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface ContributionRepository extends JpaRepository<Contribution, Long> {

    @Query("select new com.shagun.contribution.ContributionRef(c.gift.id, c.user.id, c.amountInr) from Contribution c "
            + "where c.gift.event.id = :eventId and c.status = com.shagun.contribution.ContributionStatus.ACTIVE")
    List<ContributionRef> activeRefsByEvent(@Param("eventId") Long eventId);

    @Query("select new com.shagun.contribution.ContributionRef(c.gift.id, c.user.id, c.amountInr) from Contribution c "
            + "where c.gift.id = :giftId and c.status = com.shagun.contribution.ContributionStatus.ACTIVE")
    List<ContributionRef> activeRefsByGift(@Param("giftId") Long giftId);

    @Query("select coalesce(sum(c.amountInr), 0) from Contribution c where c.gift.id = :giftId "
            + "and c.status = com.shagun.contribution.ContributionStatus.ACTIVE")
    long sumActiveByGift(@Param("giftId") Long giftId);

    @Query("select coalesce(sum(c.amountInr), 0) from Contribution c where c.gift.event.id = :eventId "
            + "and c.status = com.shagun.contribution.ContributionStatus.ACTIVE")
    long sumActiveByEvent(@Param("eventId") Long eventId);

    Optional<Contribution> findFirstByGiftIdAndUserIdAndStatus(Long giftId, Long userId, ContributionStatus status);

    @Query("select c from Contribution c join fetch c.gift g join fetch g.event e join fetch e.host "
            + "where c.user.id = :userId and c.status = com.shagun.contribution.ContributionStatus.ACTIVE "
            + "order by c.createdAt desc")
    List<Contribution> activeForUser(@Param("userId") Long userId);

    @Query("select c from Contribution c join fetch c.gift g join fetch c.user "
            + "where g.event.id = :eventId and c.status = com.shagun.contribution.ContributionStatus.ACTIVE "
            + "order by c.createdAt desc")
    List<Contribution> activeWithUserByEvent(@Param("eventId") Long eventId);
}
