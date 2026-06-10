package com.doxuanhuong.backend.repository;

import com.doxuanhuong.backend.entity.Notification;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface NotificationRepository extends JpaRepository<Notification, UUID> {
}

