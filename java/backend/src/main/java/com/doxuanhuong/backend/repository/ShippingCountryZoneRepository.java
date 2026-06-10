package com.doxuanhuong.backend.repository;

import com.doxuanhuong.backend.entity.ShippingCountryZone;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface ShippingCountryZoneRepository extends JpaRepository<ShippingCountryZone, UUID> {
}

