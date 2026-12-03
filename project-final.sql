CREATE TABLE supply_raw (
    sku                      VARCHAR2(20),
    product_type             VARCHAR2(30),
    price                    NUMBER(12,4),
    availability             NUMBER,
    number_of_products_sold  NUMBER,
    revenue_generated        NUMBER(14,4),
    customer_demographics    VARCHAR2(30),
    stock_levels             NUMBER,
    order_lead_times         NUMBER,
    order_quantities         NUMBER,
    shipping_times           NUMBER,
    shipping_carriers        VARCHAR2(30),
    shipping_costs           NUMBER(12,4),
    supplier_name            VARCHAR2(50),
    location                 VARCHAR2(50),
    supplier_lead_time       NUMBER,
    production_volumes       NUMBER,
    manufacturing_lead_time  NUMBER,
    manufacturing_costs      NUMBER(12,4),
    inspection_results       VARCHAR2(20),
    defect_rates             NUMBER(10,6),
    transportation_modes     VARCHAR2(30),
    routes                   VARCHAR2(30),
    costs                    NUMBER(14,4)
);


CREATE TABLE dim_product_type (
    product_type_id  NUMBER        PRIMARY KEY,
    product_type     VARCHAR2(30)  NOT NULL UNIQUE
);

CREATE TABLE dim_customer (
    customer_id            NUMBER        PRIMARY KEY,
    customer_demographics  VARCHAR2(30)  NOT NULL UNIQUE
);

CREATE TABLE dim_supplier (
    supplier_id    NUMBER        PRIMARY KEY,
    supplier_name  VARCHAR2(50)  NOT NULL,
    location       VARCHAR2(50)  NOT NULL,
    CONSTRAINT uq_supplier UNIQUE (supplier_name, location)
);

CREATE TABLE dim_carrier (
    carrier_id    NUMBER        PRIMARY KEY,
    carrier_name  VARCHAR2(30)  NOT NULL UNIQUE
);

CREATE TABLE dim_transport_mode (
    transport_mode_id  NUMBER        PRIMARY KEY,
    transport_mode     VARCHAR2(30)  NOT NULL UNIQUE
);

CREATE TABLE dim_route (
    route_id    NUMBER        PRIMARY KEY,
    route_name  VARCHAR2(30)  NOT NULL UNIQUE
);

CREATE TABLE dim_inspection (
    inspection_id      NUMBER        PRIMARY KEY,
    inspection_result  VARCHAR2(20)  NOT NULL UNIQUE
);


CREATE TABLE fact_supply_chain (
    sku                      VARCHAR2(20)  PRIMARY KEY,
  
    product_type_id          NUMBER NOT NULL,
    customer_id              NUMBER NOT NULL,
    supplier_id              NUMBER NOT NULL,
    carrier_id               NUMBER NOT NULL,
    transport_mode_id        NUMBER NOT NULL,
    route_id                 NUMBER NOT NULL,
    inspection_id            NUMBER NOT NULL,
    
    price                    NUMBER(12,4),
    availability             NUMBER,
    number_of_products_sold  NUMBER,
    revenue_generated        NUMBER(14,4),
    stock_levels             NUMBER,
    order_lead_times         NUMBER,
    order_quantities         NUMBER,
    shipping_times           NUMBER,
    shipping_costs           NUMBER(12,4),
    supplier_lead_time       NUMBER,
    production_volumes       NUMBER,
    manufacturing_lead_time  NUMBER,
    manufacturing_costs      NUMBER(12,4),
    defect_rates             NUMBER(10,6),
    costs                    NUMBER(14,4),
    CONSTRAINT fk_fact_product_type   FOREIGN KEY (product_type_id)  REFERENCES dim_product_type(product_type_id),
    CONSTRAINT fk_fact_customer       FOREIGN KEY (customer_id)      REFERENCES dim_customer(customer_id),
    CONSTRAINT fk_fact_supplier       FOREIGN KEY (supplier_id)      REFERENCES dim_supplier(supplier_id),
    CONSTRAINT fk_fact_carrier        FOREIGN KEY (carrier_id)       REFERENCES dim_carrier(carrier_id),
    CONSTRAINT fk_fact_transport_mode FOREIGN KEY (transport_mode_id) REFERENCES dim_transport_mode(transport_mode_id),
    CONSTRAINT fk_fact_route          FOREIGN KEY (route_id)         REFERENCES dim_route(route_id),
    CONSTRAINT fk_fact_inspection     FOREIGN KEY (inspection_id)    REFERENCES dim_inspection(inspection_id)
);


INSERT INTO dim_product_type (product_type_id, product_type)
SELECT ROW_NUMBER() OVER (ORDER BY product_type), product_type
FROM (SELECT DISTINCT product_type FROM supply_raw);

INSERT INTO dim_customer (customer_id, customer_demographics)
SELECT ROW_NUMBER() OVER (ORDER BY customer_demographics), customer_demographics
FROM (SELECT DISTINCT customer_demographics FROM supply_raw);

INSERT INTO dim_supplier (supplier_id, supplier_name, location)
SELECT ROW_NUMBER() OVER (ORDER BY supplier_name, location), supplier_name, location
FROM (SELECT DISTINCT supplier_name, location FROM supply_raw);

INSERT INTO dim_carrier (carrier_id, carrier_name)
SELECT ROW_NUMBER() OVER (ORDER BY shipping_carriers), shipping_carriers
FROM (SELECT DISTINCT shipping_carriers FROM supply_raw);

INSERT INTO dim_transport_mode (transport_mode_id, transport_mode)
SELECT ROW_NUMBER() OVER (ORDER BY transportation_modes), transportation_modes
FROM (SELECT DISTINCT transportation_modes FROM supply_raw);

INSERT INTO dim_route (route_id, route_name)
SELECT ROW_NUMBER() OVER (ORDER BY routes), routes
FROM (SELECT DISTINCT routes FROM supply_raw);

INSERT INTO dim_inspection (inspection_id, inspection_result)
SELECT ROW_NUMBER() OVER (ORDER BY inspection_results), inspection_results
FROM (SELECT DISTINCT inspection_results FROM supply_raw);


INSERT INTO fact_supply_chain
SELECT r.sku,
       pt.product_type_id, cu.customer_id, su.supplier_id, ca.carrier_id,
       tm.transport_mode_id, ro.route_id, i.inspection_id,
       r.price, r.availability, r.number_of_products_sold, r.revenue_generated,
       r.stock_levels, r.order_lead_times, r.order_quantities,
       r.shipping_times, r.shipping_costs, r.supplier_lead_time,
       r.production_volumes, r.manufacturing_lead_time, r.manufacturing_costs,
       r.defect_rates, r.costs
FROM supply_raw r
JOIN dim_product_type   pt ON pt.product_type          = r.product_type
JOIN dim_customer       cu ON cu.customer_demographics = r.customer_demographics
JOIN dim_supplier       su ON su.supplier_name = r.supplier_name AND su.location = r.location
JOIN dim_carrier        ca ON ca.carrier_name          = r.shipping_carriers
JOIN dim_transport_mode tm ON tm.transport_mode        = r.transportation_modes
JOIN dim_route          ro ON ro.route_name            = r.routes
JOIN dim_inspection     i  ON i.inspection_result      = r.inspection_results;

COMMIT;


SELECT (SELECT COUNT(*) FROM supply_raw)        AS raw_rows,
       (SELECT COUNT(*) FROM fact_supply_chain) AS fact_rows,
       (SELECT COUNT(*) FROM dim_supplier)      AS suppliers_rows,
       (SELECT COUNT(*) FROM dim_product_type)  AS product_types_rows
FROM dual;


SELECT f.sku, pt.product_type, su.supplier_name, su.location, ca.carrier_name,
       tm.transport_mode, i.inspection_result, f.price, f.revenue_generated
FROM fact_supply_chain f
JOIN dim_product_type   pt ON pt.product_type_id   = f.product_type_id
JOIN dim_supplier       su ON su.supplier_id       = f.supplier_id
JOIN dim_carrier        ca ON ca.carrier_id        = f.carrier_id
JOIN dim_transport_mode tm ON tm.transport_mode_id = f.transport_mode_id
JOIN dim_inspection     i  ON i.inspection_id      = f.inspection_id;