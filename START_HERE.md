# Kailash Mart starter kit (stand-in)

This replaces the mentor's starter kit until the real one arrives. It has the brief's five source tables at full size, with sales for the last 18 months.

**It contains 6 planted defects.** I chose them, so the real kit may have different ones. Look for them yourself first.

**Do not open `data_generator/generate.py` yet.** It gives the defects away. Tell your AI tools not to read it either.

## Start

If the practice setup is running, stop it first. Both use the same ports.

1. Copy `.env.example` to `.env`:
   ```
   cp .env.example .env
   ```
2. Open `.env` and fill in `PG_PASSWORD` and `STORAGE_PASSWORD`. Use at least 8 letters or digits.
3. Start everything. The first time, this downloads a few files:
   ```
   docker compose up -d --build --wait
   docker compose ps
   ```
4. Fill the database. This takes less than a minute on most computers:
   ```
   docker compose exec spark python data_generator/generate.py seed
   ```

`docker compose ps` should list 5 services, all `healthy`: postgres, storage, catalog, spark and spark-connect. `create-bucket` runs once and stops.

| Open | Address |
|---|---|
| Jupyter | http://localhost:8888 |
| Storage console (RustFS) | http://localhost:9001/rustfs/console/ |
| Spark UI, while a job runs | http://localhost:4040 |

## Every working day

Add new sales, then run your incremental load:

```
docker compose exec spark python data_generator/generate.py batch
```

Each batch adds the sales since the last run, corrects 20 orders and changes 3 products. **Always finish the first load before you add the first batch.**

## For Milestone 4

This adds `payment_method` to the `orders` table. Later batches fill it. The real kit may do this differently.

```
docker compose exec spark python data_generator/generate.py add-payment-method
```

## Memory

Everything together uses up to about 3.5 GB while a job runs. Until Milestone 5 you can save about 0.3 GB:

```
docker compose stop spark-connect
```

## Reading Iceberg's manifest files

Download an `.avro` file from the storage console into `notebooks/`, then run this with its name:

```
docker compose exec spark java -jar /opt/tools/avro-tools.jar tojson notebooks/FILE.avro
```

## Careful

`docker compose down -v` deletes the database and all Iceberg snapshots. The demo needs snapshots from earlier days, and they cannot be made again.
