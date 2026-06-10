package com.doxuanhuong.backend.repository;

import com.doxuanhuong.backend.entity.ProductAttributeValue;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface ProductAttributeValueRepository extends JpaRepository<ProductAttributeValue, UUID> {
}

