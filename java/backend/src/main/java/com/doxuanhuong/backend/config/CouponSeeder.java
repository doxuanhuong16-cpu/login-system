package com.doxuanhuong.backend.config;

import com.doxuanhuong.backend.entity.Coupon;
import com.doxuanhuong.backend.repository.CouponRepository;
import java.math.BigDecimal;
import java.time.OffsetDateTime;
import lombok.RequiredArgsConstructor;
import org.springframework.boot.CommandLineRunner;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.core.annotation.Order;

@Configuration
@RequiredArgsConstructor
public class CouponSeeder {

    private final CouponRepository couponRepository;

    @Bean
    @Order(3)
    CommandLineRunner seedCoupons() {
        return args -> {
            if (couponRepository.count() > 0) {
                return;
            }

            OffsetDateTime now = OffsetDateTime.now();
            couponRepository.save(Coupon.builder()
                    .code("mypromocode2020")
                    .discountType("percent")
                    .discountValue(BigDecimal.valueOf(10))
                    .startsAt(now.minusDays(1))
                    .endsAt(now.plusDays(6))
                    .active(true)
                    .build());
            couponRepository.save(Coupon.builder()
                    .code("summer2020")
                    .discountType("percent")
                    .discountValue(BigDecimal.valueOf(15))
                    .startsAt(now.minusDays(1))
                    .endsAt(now.plusDays(23))
                    .active(true)
                    .build());
            couponRepository.save(Coupon.builder()
                    .code("mypromocode2021")
                    .discountType("percent")
                    .discountValue(BigDecimal.valueOf(22))
                    .startsAt(now.minusDays(1))
                    .endsAt(now.plusDays(6))
                    .active(true)
                    .build());
        };
    }
}

