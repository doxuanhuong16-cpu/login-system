package com.doxuanhuong.backend.repository;

import com.doxuanhuong.backend.entity.User;
import com.doxuanhuong.backend.entity.BagItem;
import com.doxuanhuong.backend.entity.Product;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;

public interface BagItemRepository extends JpaRepository<BagItem, UUID> {

    @EntityGraph(attributePaths = {"product", "product.tags", "product.categories"})
    List<BagItem> findByUserOrderByCreatedAtDesc(User user);

    Optional<BagItem> findByUserAndProductAndSelectedSizeAndSelectedColor(
            User user,
            Product product,
            String selectedSize,
            String selectedColor
    );

    Optional<BagItem> findByUserAndId(User user, UUID id);

    void deleteByUserAndId(User user, UUID id);
}

