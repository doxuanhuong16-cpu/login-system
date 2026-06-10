package com.doxuanhuong.backend.repository;

import com.doxuanhuong.backend.entity.Attribute;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface AttributeRepository extends JpaRepository<Attribute, UUID> {
}

