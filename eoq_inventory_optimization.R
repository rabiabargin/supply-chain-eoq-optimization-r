library(dplyr)
library(tidyr)
library(ggplot2)

# 1. Tekstil Tedarik Zinciri ERP Veri Tablosu (Bosphorus Apparel Logistics)
# Yıllık Talep (D), Sipariş Başına Sabit Lojistik/Gümrük Maliyeti (S),
# Yıllık Birim Elde Bulundurma/Depolama Maliyeti (H), Tedarik Süresi (Lead Time - Gün)

supply_chain_data <- tibble(
  Material           = c("Organic Cotton Fabric (Roll)", "Denim Fabric (Roll)", 
                         "Zipper & Button Kit (Box)", "Basic T-Shirt Blank (Pack)"),
  Annual_Demand      = c(12000, 8500, 25000, 18000),  # Yıllık tüketim miktarı (D)
  Ordering_Cost      = c(450, 600, 180, 320),          # Sipariş başına nakliye/işlem maliyeti (S - TRY)
  Holding_Cost       = c(35, 48, 12, 22),              # Yıllık birim depolama/sigorta maliyeti (H - TRY)
  Lead_Time_Days     = c(10, 14, 5, 7),                # Tedarikçiden depoya teslim süresi (Gün)
  Daily_Demand_SD    = c(12, 9, 25, 18)                # Günlük talep dalgalanması (Standart Sapma)
)

# İstersen bu tabloyu gerçek bir şirket CSV dosyası gibi bilgisayarına da kaydedebilirsin:
# write.csv(supply_chain_data, "bosphorus_supply_chain.csv", row.names = FALSE)

print(supply_chain_data)

# 2. Ekonomik Sipariş Miktarı (EOQ), Emniyet Stoğu ve Yeniden Sipariş Noktası (ROP)
# Yıllık 365 iş/üretim günü ve %95 hizmet seviyesi (Z = 1.65) varsayımıyla

eoq_analysis <- supply_chain_data %>%
  mutate(
    Daily_Demand    = Annual_Demand / 365,
    EOQ             = round(sqrt((2 * Annual_Demand * Ordering_Cost) / Holding_Cost)),
    Orders_Per_Year = round(Annual_Demand / EOQ, 1),
    Safety_Stock    = round(1.65 * Daily_Demand_SD * sqrt(Lead_Time_Days)),
    Reorder_Point   = round((Daily_Demand * Lead_Time_Days) + Safety_Stock),
    Min_Total_Cost  = round((Annual_Demand / EOQ) * Ordering_Cost + (EOQ / 2) * Holding_Cost)
  ) %>%
  select(Material, EOQ, Orders_Per_Year, Safety_Stock, Reorder_Point, Min_Total_Cost)

print(eoq_analysis)

# 3. Maliyet Minimizasyon Eğrileri Simülasyonu ve Görselleştirme
# Sipariş miktarını 100 birimden 1500 birime kadar 25'er adımla test ediyoruz

cost_simulation <- supply_chain_data %>%
  crossing(Order_Qty = seq(100, 1500, by = 25)) %>%
  mutate(
    Annual_Ordering_Cost = (Annual_Demand / Order_Qty) * Ordering_Cost,
    Annual_Holding_Cost  = (Order_Qty / 2) * Holding_Cost,
    Total_Logistics_Cost = Annual_Ordering_Cost + Annual_Holding_Cost
  )

# Optimal EOQ noktalarını grafikte işaretlemek için özet tablo
optimal_points <- eoq_analysis %>%
  mutate(Label = paste0("EOQ: ", EOQ, " | ", format(Min_Total_Cost, big.mark = ","), " TRY"))

# 4 Panelli Maliyet Optimizasyon Grafiği
ggplot(cost_simulation, aes(x = Order_Qty)) +
  geom_line(aes(y = Total_Logistics_Cost, color = "Total Cost (Toplam Maliyet)"), linewidth = 1.2) +
  geom_line(aes(y = Annual_Holding_Cost, color = "Holding Cost (Depolama)"), linetype = "dashed", linewidth = 0.9) +
  geom_line(aes(y = Annual_Ordering_Cost, color = "Ordering Cost (Sipariş)"), linetype = "dotted", linewidth = 0.9) +
  geom_point(data = optimal_points, aes(x = EOQ, y = Min_Total_Cost), 
             shape = 23, size = 3.5, fill = "#E63946", color = "black", stroke = 1) +
  geom_text(data = optimal_points, aes(x = EOQ, y = Min_Total_Cost, label = Label),
            vjust = -1.3, hjust = 0.4, fontface = "bold", size = 3.2) +
  facet_wrap(~ Material, scales = "free_y", ncol = 2) +
  scale_color_manual(values = c(
    "Total Cost (Toplam Maliyet)" = "#1D3557",
    "Holding Cost (Depolama)"     = "#2A9D8F",
    "Ordering Cost (Sipariş)"     = "#E76F51"
  )) +
  labs(
    title    = "Supply Chain Inventory & EOQ Cost Optimization",
    subtitle = "Annual Logistics Cost Curves Across Order Quantities (Red Diamonds Indicate Optimal EOQ Points)",
    x        = "Order Quantity per Shipment (Units)",
    y        = "Annual Cost (TRY)",
    color    = "Cost Component"
  ) +
  theme_bw(base_size = 11) +
  theme(
    plot.title       = element_text(face = "bold", size = 14),
    strip.background = element_rect(fill = "#F1FAEE"),
    strip.text       = element_text(face = "bold", size = 10),
    legend.position  = "bottom"
  )


# 4. Tüm Ürünler İçin Testere Dişi Stok Döngüsü Simülasyonu (4 Panelli Sawtooth Modeli)
# Her ürünün kendi EOQ, ROP, Emniyet Stoğu ve Tedarik Süresiyle 45 günlük stok hareketi

sim_data <- supply_chain_data %>%
  left_join(eoq_analysis, by = "Material")

sawtooth_all <- lapply(1:nrow(sim_data), function(idx) {
  row <- sim_data[idx, ]
  days <- 0:45
  stock <- numeric(length(days))
  stock[1] <- row$Safety_Stock + row$EOQ  # Maksimum başlangıç stoğu
  arrival_day <- NA
  daily_use <- row$Annual_Demand / 365
  
  for (d in 2:length(days)) {
    curr <- stock[d - 1] - daily_use
    
    # Stok ROP seviyesine indiğinde sipariş tetiklenir
    if (is.na(arrival_day) && curr <= row$Reorder_Point) {
      arrival_day <- days[d] + row$Lead_Time_Days
    }
    
    # Tedarik süresi dolduğunda EOQ kadar stok depoya girer
    if (!is.na(arrival_day) && days[d] == arrival_day) {
      curr <- curr + row$EOQ
      arrival_day <- NA
    }
    
    stock[d] <- round(curr)
  }
  
  tibble(
    Material      = row$Material,
    Day           = days,
    Stock         = stock,
    Reorder_Point = row$Reorder_Point,
    Safety_Stock  = row$Safety_Stock,
    EOQ           = row$EOQ
  )
}) %>% bind_rows()

# 4 Panelli Testere Dişi Stok Döngüsü Grafiği
ggplot(sawtooth_all, aes(x = Day, y = Stock)) +
  geom_line(color = "#1D3557", linewidth = 1.1) +
  geom_area(fill = "#A8DADC", alpha = 0.35) +
  geom_hline(aes(yintercept = Reorder_Point, color = "Reorder Point (ROP)"), 
             linetype = "dashed", linewidth = 0.9) +
  geom_hline(aes(yintercept = Safety_Stock, color = "Safety Stock"), 
             linetype = "dashed", linewidth = 0.9) +
  facet_wrap(~ Material, scales = "free_y", ncol = 2) +
  scale_color_manual(values = c(
    "Reorder Point (ROP)" = "#2A9D8F",
    "Safety Stock"        = "#E63946"
  )) +
  labs(
    title    = "45-Day Multi-Material Inventory Replenishment Cycles (Sawtooth Model)",
    subtitle = "Automated Order Triggers at Material-Specific Reorder Points (ROP) & 95% Service Level Safety Stock",
    x        = "Simulation Timeline (Days)",
    y        = "Warehouse Inventory Level (Units)",
    color    = "Inventory Thresholds"
  ) +
  theme_bw(base_size = 11) +
  theme(
    plot.title       = element_text(face = "bold", size = 13.5),
    strip.background = element_rect(fill = "#F1FAEE"),
    strip.text       = element_text(face = "bold", size = 10),
    legend.position  = "bottom"
  )