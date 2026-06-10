package com.doxuanhuong.backend.repository;

import com.doxuanhuong.backend.entity.ProductSupplier;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface ProductSupplierRepository extends JpaRepository<ProductSupplier, UUID> {
}

