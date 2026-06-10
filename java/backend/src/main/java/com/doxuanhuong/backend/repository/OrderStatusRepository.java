package com.doxuanhuong.backend.repository;

import com.doxuanhuong.backend.entity.OrderStatus;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface OrderStatusRepository extends JpaRepository<OrderStatus, UUID> {
    Optional<OrderStatus> findByStatusNameIgnoreCase(String statusName);
}

