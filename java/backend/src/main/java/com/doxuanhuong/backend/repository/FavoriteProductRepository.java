package com.doxuanhuong.backend.repository;

import com.doxuanhuong.backend.entity.User;
import com.doxuanhuong.backend.entity.FavoriteProduct;
import com.doxuanhuong.backend.entity.Product;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;

public interface FavoriteProductRepository extends JpaRepository<FavoriteProduct, UUID> {

    @EntityGraph(attributePaths = {"product", "product.tags", "product.categories"})
    List<FavoriteProduct> findByUserOrderByCreatedAtDesc(User user);

    Optional<FavoriteProduct> findByUserAndProduct(User user, Product product);

    void deleteByUserAndProduct(User user, Product product);

    boolean existsByUserAndProduct(User user, Product product);
}

