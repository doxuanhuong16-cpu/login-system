package com.doxuanhuong.backend.repository;

import com.doxuanhuong.backend.entity.PaymentCard;
import com.doxuanhuong.backend.entity.User;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface PaymentCardRepository extends JpaRepository<PaymentCard, UUID> {

    List<PaymentCard> findByUserOrderByDefaultPaymentMethodDescCreatedAtAsc(User user);

    boolean existsByUser(User user);
}
