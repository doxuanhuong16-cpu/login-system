package com.doxuanhuong.backend.repository;

import com.doxuanhuong.backend.entity.Variant;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface VariantRepository extends JpaRepository<Variant, UUID> {
}

