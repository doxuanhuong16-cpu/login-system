package com.doxuanhuong.backend.controller;

public record PaymentCardRequest(
        String brand,
        String cardNumber,
        String last4,
        String cardHolderName,
        String expiryDate,
        Integer expiryMonth,
        Integer expiryYear,
        Boolean defaultPaymentMethod
) {
}
