package com.doxuanhuong.backend.repository;

import com.doxuanhuong.backend.entity.Card;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface CardRepository extends JpaRepository<Card, UUID> {
}

