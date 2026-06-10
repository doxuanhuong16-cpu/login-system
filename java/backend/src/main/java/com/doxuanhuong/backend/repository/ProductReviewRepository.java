package com.doxuanhuong.backend.repository;

import com.doxuanhuong.backend.entity.ProductReview;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;

public interface ProductReviewRepository extends JpaRepository<ProductReview, UUID> {

    @EntityGraph(attributePaths = {"product", "user"})
    List<ProductReview> findByProductIdOrderByCreatedAtDesc(UUID productId);

    boolean existsByProductIdAndUserId(UUID productId, UUID userId);
}

