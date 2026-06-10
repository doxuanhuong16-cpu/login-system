package com.doxuanhuong.backend.repository;

import com.doxuanhuong.backend.entity.Supplier;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface SupplierRepository extends JpaRepository<Supplier, UUID> {
}

