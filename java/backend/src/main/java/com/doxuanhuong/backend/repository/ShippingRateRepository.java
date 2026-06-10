package com.doxuanhuong.backend.repository;

import com.doxuanhuong.backend.entity.ShippingRate;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface ShippingRateRepository extends JpaRepository<ShippingRate, UUID> {
}

