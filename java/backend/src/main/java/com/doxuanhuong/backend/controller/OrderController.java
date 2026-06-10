package com.doxuanhuong.backend.controller;

import com.doxuanhuong.backend.controller.OrderResponse;
import com.doxuanhuong.backend.service.OrderService;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequiredArgsConstructor
public class OrderController {

    private final OrderService orderService;

    @GetMapping({"/api/orders", "/api/my-orders", "/api/users/me/orders"})
    public List<OrderResponse> findCurrentUserOrders() {
        return orderService.findCurrentUserOrders();
    }
}

