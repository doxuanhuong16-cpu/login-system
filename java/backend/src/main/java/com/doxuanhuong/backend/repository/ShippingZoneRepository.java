package com.doxuanhuong.backend.repository;

import com.doxuanhuong.backend.entity.ShippingZone;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface ShippingZoneRepository extends JpaRepository<ShippingZone, UUID> {
}

