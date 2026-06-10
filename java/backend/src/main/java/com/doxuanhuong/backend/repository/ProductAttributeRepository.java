package com.doxuanhuong.backend.repository;

import com.doxuanhuong.backend.entity.ProductAttribute;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface ProductAttributeRepository extends JpaRepository<ProductAttribute, UUID> {
}

