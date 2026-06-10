package com.doxuanhuong.backend.controller;

import com.doxuanhuong.backend.service.PaymentCardService;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/payment-methods")
@RequiredArgsConstructor
public class PaymentCardController {

    private final PaymentCardService paymentCardService;

    @GetMapping
    public List<PaymentCardResponse> findPaymentCards(Authentication authentication) {
        return paymentCardService.findPaymentCards(authentication);
    }

    @PostMapping
    public PaymentCardResponse addPaymentCard(
            @RequestBody PaymentCardRequest request,
            Authentication authentication
    ) {
        return paymentCardService.addPaymentCard(request, authentication);
    }
}
