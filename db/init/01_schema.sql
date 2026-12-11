USE pcshop;
SET NAMES utf8mb4;

CREATE TABLE users (
    id            INT AUTO_INCREMENT PRIMARY KEY,
    name          VARCHAR(100) NOT NULL,
    email         VARCHAR(150) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    role          VARCHAR(20)  NOT NULL DEFAULT 'user',
    registered_at DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_users_role CHECK (role IN ('user', 'content_manager', 'admin'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE manufacturers (
    id      INT AUTO_INCREMENT PRIMARY KEY,
    name    VARCHAR(100) NOT NULL UNIQUE,
    country VARCHAR(100)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE categories (
    id          INT AUTO_INCREMENT PRIMARY KEY,
    name        VARCHAR(100) NOT NULL UNIQUE,
    parent_type VARCHAR(30)  NOT NULL,
    CONSTRAINT chk_categories_type CHECK (parent_type IN ('component', 'peripheral'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE components (
    id              INT AUTO_INCREMENT PRIMARY KEY,
    name            VARCHAR(150)  NOT NULL,
    category_id     INT           NOT NULL,
    manufacturer_id INT           NOT NULL,
    price           DECIMAL(10,2) NOT NULL,
    stock_qty       INT           NOT NULL DEFAULT 0,
    CONSTRAINT chk_components_price CHECK (price > 0),
    CONSTRAINT chk_components_stock CHECK (stock_qty >= 0),
    CONSTRAINT fk_components_category
        FOREIGN KEY (category_id) REFERENCES categories (id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_components_manufacturer
        FOREIGN KEY (manufacturer_id) REFERENCES manufacturers (id)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE component_specs (
    component_id INT          NOT NULL,
    spec_name    VARCHAR(50)  NOT NULL,
    spec_value   VARCHAR(100) NOT NULL,
    PRIMARY KEY (component_id, spec_name),
    CONSTRAINT chk_specs_connection CHECK (
        spec_name <> 'Тип підключення'
        OR spec_value IN ('USB', 'Бездротовий', 'Bluetooth')
    ),
    CONSTRAINT fk_specs_component
        FOREIGN KEY (component_id) REFERENCES components (id)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE builds (
    id         INT AUTO_INCREMENT PRIMARY KEY,
    user_id    INT          NOT NULL,
    name       VARCHAR(100) NOT NULL,
    created_at DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_builds_user
        FOREIGN KEY (user_id) REFERENCES users (id)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE build_components (
    build_id     INT NOT NULL,
    component_id INT NOT NULL,
    qty          INT NOT NULL DEFAULT 1,
    PRIMARY KEY (build_id, component_id),
    CONSTRAINT chk_build_qty CHECK (qty > 0),
    CONSTRAINT fk_bc_build
        FOREIGN KEY (build_id) REFERENCES builds (id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_bc_component
        FOREIGN KEY (component_id) REFERENCES components (id)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE orders (
    id         INT AUTO_INCREMENT PRIMARY KEY,
    user_id    INT         NOT NULL,
    order_date DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    status     VARCHAR(20) NOT NULL DEFAULT 'new',
    CONSTRAINT chk_orders_status CHECK (status IN ('new', 'processing', 'shipped', 'completed', 'cancelled')),
    CONSTRAINT fk_orders_user
        FOREIGN KEY (user_id) REFERENCES users (id)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE order_items (
    order_id       INT           NOT NULL,
    component_id   INT           NOT NULL,
    qty            INT           NOT NULL DEFAULT 1,
    price_at_order DECIMAL(10,2) NOT NULL,
    PRIMARY KEY (order_id, component_id),
    CONSTRAINT chk_item_qty CHECK (qty > 0),
    CONSTRAINT chk_item_price CHECK (price_at_order > 0),
    CONSTRAINT fk_oi_order
        FOREIGN KEY (order_id) REFERENCES orders (id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_oi_component
        FOREIGN KEY (component_id) REFERENCES components (id)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
