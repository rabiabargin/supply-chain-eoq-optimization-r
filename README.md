# Supply Chain Inventory & EOQ Cost Optimization in R

## Project Overview
This project models inventory replenishment and logistics cost minimization for an apparel manufacturer (**Bosphorus Apparel Logistics**) using **R (`dplyr`, `tidyr`, `ggplot2`)**. By applying the **Economic Order Quantity (EOQ)** model alongside stochastic **Safety Stock** and **Reorder Point (ROP)** calculations (at a 95% service level, $Z = 1.65$), the analysis determines optimal order sizing and simulates multi-material replenishment cycles across four core production items.

## Optimal Inventory Policy Summary

| Material | Optimal Order Qty (EOQ) | Orders / Year | Safety Stock | Reorder Point (ROP) | Min. Annual Cost |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **Organic Cotton Fabric (Roll)** | 555 rolls | 21.6 | 63 rolls | 392 rolls | 19,442 TRY |
| **Denim Fabric (Roll)** | 461 rolls | 18.4 | 56 rolls | 382 rolls | 22,127 TRY |
| **Zipper & Button Kit (Box)** | 866 boxes | 28.9 | 92 boxes | 434 boxes | 10,392 TRY |
| **Basic T-Shirt Blank (Pack)** | 724 packs | 24.9 | 79 packs | 424 packs | 15,920 TRY |

## Visualizations

### 1. Cost Optimization Curves (EOQ Equilibrium)
![Supply Chain EOQ Cost Optimization](eoq_cost_optimization.png)

### 2. 45-Day Multi-Material Replenishment Cycles (Sawtooth Model)
![45-Day Sawtooth Inventory Cycles](eoq_sawtooth_cycle.png)

## Key Operational & Financial Takeaways
- **Cost-Minimization Equilibrium:** Across all materials, total annual logistics cost reaches its global minimum precisely where annual ordering cost equals annual holding cost.
- **Buffer Against Demand Volatility:** Integrating a **95% service level Safety Stock** prevents stockouts during supplier lead times (5–14 days) without inflating warehouse holding expenses.
- **Automated ERP Trigger Rules:** Procurement triggers are standardized at exact **Reorder Points (ROP)**—ensuring fresh EOQ shipments arrive right as inventory approaches the safety stock threshold.

## Tech Stack
- **Language:** R (v4.6+)
- **Libraries:** `dplyr`, `tidyr`, `ggplot2`
