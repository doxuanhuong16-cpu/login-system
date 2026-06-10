package com.doxuanhuong.backend.controller;

import com.doxuanhuong.backend.entity.PaymentCard;
import java.util.UUID;

public record PaymentCardResponse(
        UUID id,
        String brand,
        String last4,
        String cardHolderName,
        String expiryDate,
        Boolean defaultPaymentMethod
) {
    public static PaymentCardResponse from(PaymentCard card) {
        return new PaymentCardResponse(
                card.getId(),
                card.getBrand(),
                card.getLast4(),
                card.getCardHolderName(),
                card.getExpiryDate(),
                card.getDefaultPaymentMethod()
        );
    }
}
