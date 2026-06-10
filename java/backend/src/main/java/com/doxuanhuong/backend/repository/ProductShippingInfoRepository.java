package com.doxuanhuong.backend.repository;

import com.doxuanhuong.backend.entity.ProductShippingInfo;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface ProductShippingInfoRepository extends JpaRepository<ProductShippingInfo, UUID> {
}

