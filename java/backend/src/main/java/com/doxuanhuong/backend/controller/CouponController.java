package com.doxuanhuong.backend.controller;

import com.doxuanhuong.backend.controller.CouponResponse;
import com.doxuanhuong.backend.entity.Coupon;
import com.doxuanhuong.backend.repository.CouponRepository;
import java.time.OffsetDateTime;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/coupons")
@RequiredArgsConstructor
public class CouponController {

    private final CouponRepository couponRepository;

    @GetMapping
    public List<CouponResponse> findAvailableCoupons() {
        OffsetDateTime now = OffsetDateTime.now();
        return couponRepository.findByActiveTrueOrderByEndsAtAsc().stream()
                .filter(coupon -> isAvailable(coupon, now))
                .map(CouponResponse::from)
                .toList();
    }

    private boolean isAvailable(Coupon coupon, OffsetDateTime now) {
        boolean started = coupon.getStartsAt() == null || !coupon.getStartsAt().isAfter(now);
        boolean notExpired = coupon.getEndsAt() == null || !coupon.getEndsAt().isBefore(now);
        return started && notExpired;
    }
}

