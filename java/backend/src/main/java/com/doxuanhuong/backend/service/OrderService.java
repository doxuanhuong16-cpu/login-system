package com.doxuanhuong.backend.service;

import com.doxuanhuong.backend.controller.OrderResponse;
import com.doxuanhuong.backend.entity.Customer;
import com.doxuanhuong.backend.entity.Order;
import com.doxuanhuong.backend.entity.OrderItem;
import com.doxuanhuong.backend.entity.OrderStatus;
import com.doxuanhuong.backend.entity.Product;
import com.doxuanhuong.backend.entity.User;
import com.doxuanhuong.backend.repository.CustomerRepository;
import com.doxuanhuong.backend.repository.OrderItemRepository;
import com.doxuanhuong.backend.repository.OrderRepository;
import com.doxuanhuong.backend.repository.OrderStatusRepository;
import com.doxuanhuong.backend.repository.ProductRepository;
import com.doxuanhuong.backend.repository.UserRepository;
import java.math.BigDecimal;
import java.time.OffsetDateTime;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class OrderService {

    private final OrderRepository orderRepository;
    private final OrderItemRepository orderItemRepository;
    private final OrderStatusRepository orderStatusRepository;
    private final CustomerRepository customerRepository;
    private final ProductRepository productRepository;
    private final UserRepository userRepository;

    @Transactional
    public List<OrderResponse> findCurrentUserOrders() {
        Customer customer = currentCustomer();
        seedOrdersIfEmpty(customer);
        return orderRepository.findByCustomerOrderByCreatedAtDesc(customer).stream()
                .map(OrderResponse::from)
                .toList();
    }

    private Customer currentCustomer() {
        String email = currentEmail();
        return customerRepository.findByEmailIgnoreCase(email)
                .orElseGet(() -> createCustomer(email));
    }

    private Customer createCustomer(String email) {
        User user = userRepository.findByEmailIgnoreCase(email).orElse(null);
        String fullName = user == null ? "" : user.getFullName();
        String[] names = splitName(fullName);
        return customerRepository.save(Customer.builder()
                .firstName(names[0])
                .lastName(names[1])
                .email(email)
                .active(true)
                .build());
    }

    private String currentEmail() {
        var authentication = SecurityContextHolder.getContext().getAuthentication();
        if (authentication == null || authentication.getName() == null || authentication.getName().isBlank()) {
            throw new RuntimeException("Authentication is required");
        }
        return authentication.getName();
    }

    private String[] splitName(String fullName) {
        if (fullName == null || fullName.isBlank()) {
            return new String[]{"Customer", "Account"};
        }
        String trimmed = fullName.trim();
        int spaceIndex = trimmed.lastIndexOf(' ');
        if (spaceIndex < 0) {
            return new String[]{trimmed, "Account"};
        }
        return new String[]{trimmed.substring(0, spaceIndex), trimmed.substring(spaceIndex + 1)};
    }

    private void seedOrdersIfEmpty(Customer customer) {
        if (orderRepository.existsByCustomer(customer)) {
            return;
        }

        Product product = productRepository.findAll().stream()
                .findFirst()
                .orElseThrow(() -> new RuntimeException("No products available"));
        OrderStatus delivered = status("Delivered", "#2AA952");
        OrderStatus processing = status("Processing", "#222222");
        OrderStatus cancelled = status("Cancelled", "#F44336");

        createOrder(customer, product, delivered, 3, BigDecimal.valueOf(112), OffsetDateTime.now().minusDays(2));
        createOrder(customer, product, delivered, 3, BigDecimal.valueOf(112), OffsetDateTime.now().minusDays(6));
        createOrder(customer, product, delivered, 3, BigDecimal.valueOf(112), OffsetDateTime.now().minusDays(10));
        createOrder(customer, product, processing, 2, BigDecimal.valueOf(76), OffsetDateTime.now().minusDays(1));
        createOrder(customer, product, cancelled, 1, BigDecimal.valueOf(43), OffsetDateTime.now().minusDays(14));
    }

    private OrderStatus status(String name, String color) {
        return orderStatusRepository.findByStatusNameIgnoreCase(name)
                .orElseGet(() -> orderStatusRepository.save(OrderStatus.builder()
                        .statusName(name)
                        .color(color)
                        .build()));
    }

    private void createOrder(
            Customer customer,
            Product product,
            OrderStatus status,
            int quantity,
            BigDecimal total,
            OffsetDateTime createdAt
    ) {
        Order order = Order.builder()
                .customer(customer)
                .orderStatus(status)
                .totalAmount(total)
                .shippingAddress("Default shipping address")
                .build();
        order.setCreatedAt(createdAt);
        order.setUpdatedAt(createdAt);
        Order savedOrder = orderRepository.save(order);

        BigDecimal unitPrice = quantity == 0 ? total : total.divide(BigDecimal.valueOf(quantity), 2, java.math.RoundingMode.HALF_UP);
        OrderItem item = OrderItem.builder()
                .order(savedOrder)
                .product(product)
                .quantity(quantity)
                .unitPrice(unitPrice)
                .build();
        item.setCreatedAt(createdAt);
        item.setUpdatedAt(createdAt);
        orderItemRepository.save(item);
    }
}

