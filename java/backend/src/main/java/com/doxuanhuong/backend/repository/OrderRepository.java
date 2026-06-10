package com.doxuanhuong.backend.repository;

import com.doxuanhuong.backend.entity.Order;
import com.doxuanhuong.backend.entity.Customer;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;

public interface OrderRepository extends JpaRepository<Order, UUID> {
    @EntityGraph(attributePaths = {"orderStatus", "orderItems", "orderItems.product"})
    List<Order> findByCustomerOrderByCreatedAtDesc(Customer customer);

    boolean existsByCustomer(Customer customer);
}

