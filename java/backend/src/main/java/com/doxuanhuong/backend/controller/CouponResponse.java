package com.doxuanhuong.backend.controller;

import com.doxuanhuong.backend.entity.Coupon;
import java.math.BigDecimal;
import java.time.OffsetDateTime;
import java.time.temporal.ChronoUnit;
import java.util.UUID;

public record CouponResponse(
        UUID id,
        String code,
        String title,
        String discountType,
        BigDecimal discountValue,
        Integer discountPercent,
        Integer daysRemaining,
        OffsetDateTime startsAt,
        OffsetDateTime endsAt,
        OffsetDateTime expiresAt,
        Boolean active,
        String imageUrl
) {

    public static CouponResponse from(Coupon coupon) {
        OffsetDateTime now = OffsetDateTime.now();
        int daysRemaining = coupon.getEndsAt() == null
                ? 0
                : Math.max(0, (int) ChronoUnit.DAYS.between(now, coupon.getEndsAt()));

        return new CouponResponse(
                coupon.getId(),
                coupon.getCode(),
                titleFor(coupon),
                coupon.getDiscountType(),
                coupon.getDiscountValue(),
                discountPercent(coupon),
                daysRemaining,
                coupon.getStartsAt(),
                coupon.getEndsAt(),
                coupon.getEndsAt(),
                coupon.getActive(),
                imageUrlFor(coupon)
        );
    }

    private static Integer discountPercent(Coupon coupon) {
        BigDecimal value = coupon.getDiscountValue();
        if (value == null) {
            return 0;
        }
        return value.setScale(0, java.math.RoundingMode.HALF_UP).intValue();
    }

    private static String titleFor(Coupon coupon) {
        String code = coupon.getCode() == null ? "" : coupon.getCode().toLowerCase();
        if (code.contains("summer")) {
            return "Summer Sale";
        }
        return "Personal offer";
    }

    private static String imageUrlFor(Coupon coupon) {
        String code = coupon.getCode() == null ? "" : coupon.getCode().toLowerCase();
        if (code.contains("summer")) {
            return "/images/products/cloth2.jpg";
        }
        return "";
    }
}

