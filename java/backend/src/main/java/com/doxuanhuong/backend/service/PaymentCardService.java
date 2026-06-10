package com.doxuanhuong.backend.service;

import com.doxuanhuong.backend.controller.PaymentCardRequest;
import com.doxuanhuong.backend.controller.PaymentCardResponse;
import com.doxuanhuong.backend.entity.PaymentCard;
import com.doxuanhuong.backend.entity.User;
import com.doxuanhuong.backend.repository.PaymentCardRepository;
import com.doxuanhuong.backend.repository.UserRepository;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.Authentication;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class PaymentCardService {

    private final PaymentCardRepository paymentCardRepository;
    private final UserRepository userRepository;

    @Transactional
    public List<PaymentCardResponse> findPaymentCards(Authentication authentication) {
        User user = resolveCurrentUser(authentication);
        seedPaymentCardsIfEmpty(user);
        return paymentCardRepository.findByUserOrderByDefaultPaymentMethodDescCreatedAtAsc(user).stream()
                .map(PaymentCardResponse::from)
                .toList();
    }

    @Transactional
    public PaymentCardResponse addPaymentCard(PaymentCardRequest request, Authentication authentication) {
        User user = resolveCurrentUser(authentication);
        boolean makeDefault = Boolean.TRUE.equals(request.defaultPaymentMethod());
        if (makeDefault) {
            clearDefaultPaymentCard(user);
        }

        PaymentCard card = PaymentCard.builder()
                .user(user)
                .brand(firstNonBlank(request.brand(), brandFromCardNumber(request.cardNumber())))
                .last4(last4(request))
                .cardHolderName(firstNonBlank(request.cardHolderName(), user.getFullName(), "Jennyfer Doe"))
                .expiryDate(expiryDate(request))
                .defaultPaymentMethod(makeDefault)
                .build();

        return PaymentCardResponse.from(paymentCardRepository.save(card));
    }

    private void seedPaymentCardsIfEmpty(User user) {
        if (paymentCardRepository.existsByUser(user)) {
            return;
        }

        paymentCardRepository.save(PaymentCard.builder()
                .user(user)
                .brand("Mastercard")
                .last4("3947")
                .cardHolderName("Jennyfer Doe")
                .expiryDate("05/23")
                .defaultPaymentMethod(true)
                .build());
        paymentCardRepository.save(PaymentCard.builder()
                .user(user)
                .brand("Visa")
                .last4("4546")
                .cardHolderName("Jennyfer Doe")
                .expiryDate("11/22")
                .defaultPaymentMethod(false)
                .build());
    }

    private void clearDefaultPaymentCard(User user) {
        paymentCardRepository.findByUserOrderByDefaultPaymentMethodDescCreatedAtAsc(user)
                .forEach(card -> {
                    if (Boolean.TRUE.equals(card.getDefaultPaymentMethod())) {
                        card.setDefaultPaymentMethod(false);
                    }
                });
    }

    private User resolveCurrentUser(Authentication authentication) {
        if (authentication == null || authentication.getName() == null) {
            throw new RuntimeException("Authentication is required");
        }

        return userRepository.findByEmailIgnoreCase(authentication.getName())
                .orElseThrow(() -> new RuntimeException("User not found"));
    }

    private String last4(PaymentCardRequest request) {
        String explicitLast4 = normalize(request.last4());
        if (explicitLast4 != null && explicitLast4.length() >= 4) {
            return explicitLast4.substring(explicitLast4.length() - 4);
        }

        String cardNumber = normalize(request.cardNumber());
        if (cardNumber != null) {
            String digits = cardNumber.replaceAll("\\D", "");
            if (digits.length() >= 4) {
                return digits.substring(digits.length() - 4);
            }
        }

        return "3947";
    }

    private String expiryDate(PaymentCardRequest request) {
        String expiryDate = normalize(request.expiryDate());
        if (expiryDate != null) {
            return expiryDate;
        }

        Integer month = request.expiryMonth();
        Integer year = request.expiryYear();
        if (month != null && year != null) {
            return "%02d/%02d".formatted(month, year % 100);
        }

        return "05/23";
    }

    private String brandFromCardNumber(String cardNumber) {
        String normalized = normalize(cardNumber);
        if (normalized == null) {
            return "Mastercard";
        }

        String digits = normalized.replaceAll("\\D", "");
        return digits.startsWith("4") ? "Visa" : "Mastercard";
    }

    private String firstNonBlank(String... values) {
        for (String value : values) {
            String normalized = normalize(value);
            if (normalized != null) {
                return normalized;
            }
        }
        return "";
    }

    private String normalize(String value) {
        if (value == null || value.isBlank()) {
            return null;
        }
        return value.trim();
    }
}
