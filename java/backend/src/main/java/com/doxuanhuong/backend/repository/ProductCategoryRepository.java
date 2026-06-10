package com.doxuanhuong.backend.repository;

import com.doxuanhuong.backend.entity.ProductCategory;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface ProductCategoryRepository extends JpaRepository<ProductCategory, UUID> {

    boolean existsByProductIdAndCategoryId(UUID productId, UUID categoryId);
}

