# Лабораторна робота №5. Адміністрування БД (варіант 12 — «Архітектура ПК»)

## Структура

lab5/
├── docker-compose.yml
├── .env.example            
├── .env                    
├── conf/primary.cnf        
├── conf/replica.cnf        
├── db/init/                
├── sql/                   
├── scripts/               
└── backups/               

## Крок 1. Запуск стенда

```bash
cp .env.example .env
docker compose up -d
docker compose ps
docker compose exec primary sh -c 'mysql -uroot -p"$MYSQL_ROOT_PASSWORD" -e "SELECT @@server_id, @@gtid_mode, @@log_bin"'
docker compose exec replica sh -c 'mysql -uroot -p"$MYSQL_ROOT_PASSWORD" -e "SELECT @@server_id, @@gtid_mode"'
```

Повне перестворення стенда: `docker compose down -v && docker compose up -d`.

## Крок 2. Облікові записи

```bash
docker compose exec -T primary sh -c 'mysql -uroot -p"$MYSQL_ROOT_PASSWORD"' < sql/01_users.sql
```

Ролі `app_rw` (CRUD) і `reporting_ro` (читання); користувачі `app_user`, `report_user`, службові `backup_user` і `repl`.
Після перевірки блокування: `ALTER USER 'app_user'@'%' ACCOUNT UNLOCK;`

## Крок 3. Журнали

Повільних запитів (`slow.log`, поріг 0,5 с) і бінарний вмикаються в `conf/primary.cnf`; загальний журнал вмикається лише на час налагодження:
`SET GLOBAL general_log = ON;` … `SET GLOBAL general_log = OFF;`

## Крок 4. Резервна копія

```bash
bash scripts/backup.sh          
bash scripts/verify_backup.sh  
```

Розклад (cron): `15 2 * * * cd /lab5 && bash scripts/backup.sh >> backups/backup.log 2>&1`

## Крок 5. Відновлення на момент часу (PITR)

1. `bash scripts/backup.sh`, потім `gunzip -c backups/<копія>.sql.gz | grep -m1 "CHANGE MASTER"` — файл і позиція журналу.
2. Легітимні зміни (INSERT/UPDATE), потім «аварія»: `DELETE FROM order_items;`
3. `SHOW BINLOG EVENTS IN 'binlog.00000N' FROM <позиція>;` — знайти `Delete_rows`; позиція події `Gtid` перед ним — `stop-position`.
4. Пересоздати БД із копії та застосувати журнал:
   `mysqlbinlog --skip-gtids --start-position=<з копії> --stop-position=<Gtid перед аварією> --database=pcshop /var/lib/mysql/binlog.00000N | mysql -uroot -p…`

## Крок 6. Реплікація

```bash
docker compose exec replica sh -c 'mysql -uroot -p"$MYSQL_ROOT_PASSWORD" -e "RESET MASTER"'
docker compose exec replica sh -c 'mysqldump -hprimary -uroot -p"$MYSQL_ROOT_PASSWORD" \
    --single-transaction --routines --triggers --events --databases pcshop \
  | mysql -uroot -p"$MYSQL_ROOT_PASSWORD"'
docker compose exec -T replica sh -c 'mysql -uroot -p"$MYSQL_ROOT_PASSWORD"' < sql/02_replication.sql
```

У `SHOW REPLICA STATUS` мають бути `Replica_IO_Running: Yes`, `Replica_SQL_Running: Yes`, порожні помилки, `Seconds_Behind_Source: 0`.
**Репліка не замінює резервну копію:** помилкове `DELETE` на primary так само виконується на replica.

