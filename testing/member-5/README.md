Run from Windows PowerShell in this folder. Close other writers to equiptrack_team.
py -m pip install "psycopg[binary]"
py run_tests.py
Enter host, port and six passwords privately at prompts. No passwords are saved.
All write tests roll back. Sequence values may advance despite rollback; no reset is attempted.
Actual login checks and borrower submissions use separate connections. Cross-actor lifecycle uses SET LOCAL SESSION AUTHORIZATION within a single owner transaction so all test rows can roll back together. This is not a multi-connection lifecycle test.
Upload M5_3_results.csv. Any FAIL or skipped stage blocks approval. Do not run cleanup yet.
