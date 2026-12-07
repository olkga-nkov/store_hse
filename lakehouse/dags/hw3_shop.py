from datetime import timedelta
from pathlib import Path

import pendulum
from airflow.decorators import dag, task
from airflow.operators.python import get_current_context
from airflow.providers.trino.hooks.trino import TrinoHook


SQL_DIR = Path("/opt/hw3/sql")


def execute_sql(filename, ds=None):
    sql = (SQL_DIR / filename).read_text(encoding="utf-8")

    if ds is not None:
        sql = sql.replace("{{ ds }}", ds)

    hook = TrinoHook(trino_conn_id="trino_shop")
    hook.run(sql, split_statements=True)


@dag(
    dag_id="hw3_shop",
    schedule="@daily",
    start_date=pendulum.datetime(2026, 3, 1, tz="UTC"),
    end_date=pendulum.datetime(2026, 7, 12, tz="UTC"),
    catchup=True,
    max_active_runs=1,
    default_args={
        "retries": 2,
        "retry_delay": timedelta(minutes=5),
    },
    tags=["hw3", "shop"],
)
def hw3_shop():

    @task
    def staging():
        execute_sql("staging.sql")

    @task
    def intermediate():
        execute_sql("intermediate.sql")

    @task
    def facts():
        ds = get_current_context()["ds"]
        execute_sql("facts.sql", ds)

    @task
    def dimensions():
        execute_sql("dimensions.sql")

    @task
    def check():
        ds = get_current_context()["ds"]
        sql = (SQL_DIR / "check_day.sql").read_text(encoding="utf-8")
        sql = sql.replace("{{ ds }}", ds)

        hook = TrinoHook(trino_conn_id="trino_shop")
        errors = hook.get_records(sql)

        if errors:
            raise ValueError(f"Проверка данных за {ds} не пройдена: {errors}")

    staging() >> intermediate() >> facts() >> dimensions() >> check()


hw3_shop()
