package com.doxuanhuong.backend.repository;

import com.doxuanhuong.backend.entity.Tag;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface TagRepository extends JpaRepository<Tag, UUID> {

    Optional<Tag> findByTagNameIgnoreCase(String tagName);
}

