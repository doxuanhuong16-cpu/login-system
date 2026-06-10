package com.doxuanhuong.backend.repository;

import com.doxuanhuong.backend.entity.Coupon;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface CouponRepository extends JpaRepository<Coupon, UUID> {
    List<Coupon> findByActiveTrueOrderByEndsAtAsc();
}

