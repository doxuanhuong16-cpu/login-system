package com.doxuanhuong.backend.repository;

import com.doxuanhuong.backend.entity.Product;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface ProductRepository extends JpaRepository<Product, UUID> {

    @EntityGraph(attributePaths = {"tags", "categories"})
    @Query("""
            select distinct p
            from Product p
            left join p.tags t
            left join p.categories c
            where (:published is null or p.published = :published)
              and (:type is null or lower(p.productType) = :type)
              and (:tag is null or lower(t.tagName) = :tag)
              and (:category is null or lower(c.categoryName) = :category)
            order by p.createdAt desc
            """)
    List<Product> findCatalogProducts(
            @Param("published") Boolean published,
            @Param("type") String type,
            @Param("tag") String tag,
            @Param("category") String category
    );

    @EntityGraph(attributePaths = {"tags", "categories"})
    Optional<Product> findWithTagsById(UUID id);

    @EntityGraph(attributePaths = {"tags", "categories"})
    Optional<Product> findBySlug(String slug);

    Optional<Product> findFirstByProductNameIgnoreCaseAndBrandIgnoreCase(String productName, String brand);

    Optional<Product> findFirstByProductNameIgnoreCase(String productName);

    Optional<Product> findFirstByProductNameContainingIgnoreCase(String productName);

    @EntityGraph(attributePaths = {"tags", "categories"})
    @Query("""
            select distinct p
            from Product p
            join p.categories c
            where p.id <> :productId
              and p.published = true
              and c.id in (
                  select targetCategory.id
                  from Product target
                  join target.categories targetCategory
                  where target.id = :productId
              )
            order by p.createdAt desc
            """)
    List<Product> findRecommendationsByProductId(
            @Param("productId") UUID productId,
            Pageable pageable
    );

    boolean existsBySlug(String slug);
}

