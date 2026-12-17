# Synthetic data generator

These scripts generated the synthetic dataset `raw_product_analytics` in BigQuery
(GCP project `adtech-auction-analytics`): a used-vehicle marketplace with programmatic
ads (requests, bids, impressions, clicks), paid listing promotions, product events and A/B experiments.

All data is synthetic. No real or employer data was used.

- `generate_pa.py`: entry point. Builds the tables and injects known data-quality anomalies.
- `validate_pa.py`: local checks on a generated run (no BigQuery).

**Reference only.** The dataset already exists and this project does not regenerate it.
These two files are not runnable on their own: they import helper modules
(`ads`, `anomalies`, `behaviour`, `catalog`, `entities`, `pa_config`, `sealed`, `storage_pa`)
from the original generator project, which are not included here. Experiment
parameters are sealed outside the repo and are not published.
