-- Лабораторна робота № 5. Крок 6: налаштування репліки (виконується на REPLICA від root)
-- Передумова: дамп основного сервера вже завантажено в replica (див. README, п. 6.1)

CHANGE REPLICATION SOURCE TO
  SOURCE_HOST = 'primary',            -- ім'я сервісу в docker-compose (внутрішня мережа)
  SOURCE_PORT = 3306,
  SOURCE_USER = 'repl',
  SOURCE_PASSWORD = 'Repl#Pass2026',
  SOURCE_AUTO_POSITION = 1,           -- GTID: репліка сама знаходить, з якого місця продовжити
  GET_SOURCE_PUBLIC_KEY = 1;          -- обмін паролем для caching_sha2_password без TLS-сертифікатів

START REPLICA;

-- репліка лише для читання (зберігається після перезапуску)
SET PERSIST read_only = ON;
SET PERSIST super_read_only = ON;

SHOW REPLICA STATUS\G
