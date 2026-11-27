package com.shagun.reservation;

import java.util.List;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface ReservationRepository extends JpaRepository<Reservation, Long> {

    @Query("select new com.shagun.reservation.ReservationRef(r.gift.id, r.user.id) from Reservation r "
            + "where r.gift.event.id = :eventId and r.status = com.shagun.reservation.ReservationStatus.ACTIVE")
    List<ReservationRef> activeRefsByEvent(@Param("eventId") Long eventId);

    @Query("select new com.shagun.reservation.ReservationRef(r.gift.id, r.user.id) from Reservation r "
            + "where r.gift.id = :giftId and r.status = com.shagun.reservation.ReservationStatus.ACTIVE")
    List<ReservationRef> activeRefsByGift(@Param("giftId") Long giftId);

    @Query("select count(r) from Reservation r where r.gift.id = :giftId "
            + "and r.status = com.shagun.reservation.ReservationStatus.ACTIVE")
    long countActiveByGift(@Param("giftId") Long giftId);

    @Query("select count(r) from Reservation r where r.gift.event.id = :eventId "
            + "and r.status = com.shagun.reservation.ReservationStatus.ACTIVE")
    long countActiveByEvent(@Param("eventId") Long eventId);

    Optional<Reservation> findFirstByGiftIdAndUserIdAndStatus(Long giftId, Long userId, ReservationStatus status);

    @Query("select r from Reservation r join fetch r.gift g join fetch g.event e join fetch e.host "
            + "where r.user.id = :userId and r.status = com.shagun.reservation.ReservationStatus.ACTIVE "
            + "order by r.createdAt desc")
    List<Reservation> activeForUser(@Param("userId") Long userId);

    @Query("select r from Reservation r join fetch r.gift g join fetch r.user "
            + "where g.event.id = :eventId and r.status = com.shagun.reservation.ReservationStatus.ACTIVE "
            + "order by r.createdAt desc")
    List<Reservation> activeWithUserByEvent(@Param("eventId") Long eventId);
}
