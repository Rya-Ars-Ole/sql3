from labtest.db import connect


def run() -> None:
    with connect(autocommit=True) as connection:
        row = connection.execute(
            """
            SELECT
                current_database(),
                current_user,
                current_setting('server_version'),
                (SELECT profile FROM lab_admin.dataset_metadata)
            """
        ).fetchone()

    print(
        f"database={row[0]} user={row[1]} "
        f"version={row[2]} profile={row[3]}"
    )
