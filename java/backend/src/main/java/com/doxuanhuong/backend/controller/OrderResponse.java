package com.doxuanhuong.backend.controller;

import com.doxuanhuong.backend.entity.Order;
import com.doxuanhuong.backend.entity.OrderItem;
import java.math.BigDecimal;
import java.time.OffsetDateTime;
import java.util.List;
import java.util.UUID;

public record OrderResponse(
        UUID id,
        String orderNumber,
        String trackingNumber,
        Integer quantity,
        BigDecimal totalAmount,
        String status,
        String orderStatus,
        OffsetDateTime createdAt,
        OffsetDateTime date,
        List<OrderItemResponse> items
) {

    public static OrderResponse from(Order order) {
        List<OrderItem> orderItems = order.getOrderItems() == null ? List.of() : order.getOrderItems();
        int quantity = orderItems.stream()
                .map(OrderItem::getQuantity)
                .mapToInt(value -> value == null ? 1 : value)
                .sum();
        BigDecimal total = order.getTotalAmount() == null ? BigDecimal.ZERO : order.getTotalAmount();
        String status = order.getOrderStatus() == null ? "Delivered" : order.getOrderStatus().getStatusName();

        return new OrderResponse(
                order.getId(),
                orderNumber(order),
                trackingNumber(order),
                quantity,
                total,
                status,
                status,
                order.getCreatedAt(),
                order.getCreatedAt(),
                orderItems.stream().map(OrderItemResponse::from).toList()
        );
    }

    private static String orderNumber(Order order) {
        String digits = order.getId().toString().replaceAll("[^0-9]", "");
        if (digits.length() >= 7) {
            return digits.substring(0, 7);
        }
        return "1947034";
    }

    private static String trackingNumber(Order order) {
        String compact = order.getId().toString().replace("-", "").toUpperCase();
        return "IW" + compact.substring(0, Math.min(10, compact.length()));
    }
}

