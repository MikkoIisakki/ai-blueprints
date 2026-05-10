---
name: test-driven-development
description: TDD process, test pyramid, naming conventions, fixture patterns, and how to write Given/When/Then tests. For engineer use.
---

# Test-Driven Development

## The TDD Cycle

**Red -> Green -> Refactor. Always in this order.**

```
1. Read the acceptance criterion (Given/When/Then from product-manager)
2. Write a test that captures the criterion — run it, confirm it FAILS (Red)
3. Write the minimum code to make it pass — run it, confirm it PASSES (Green)
4. Clean up the code without breaking the test (Refactor)
5. Repeat for the next criterion
```

If you write code before a failing test exists, you are not doing TDD. Stop, write the test first.

---

## Test Pyramid

```
        /\
       /  \   E2E (rare — manual or smoke tests only)
      /----\
     / Integ \  Integration tests — real DB, real HTTP client
    /----------\
   /   Unit     \  Unit tests — pure functions, no I/O, fast
  /______________\
```

- **Unit tests**: majority of tests. Pure functions. No DB, no network. Run in < 1 s total.
- **Integration tests**: real DB (Postgres in a container, not SQLite substitution). Cover storage layer and API endpoints. Run in CI.
- **E2E**: smoke tests against the deployed system, or manual verification for early-stage projects.

---

## File Structure

```
tests/
  unit/
    <module>/
      test_<thing>.py
  integration/
    test_<endpoint>.py
    test_<repository>.py
  fixtures/         <- test data, sample files
  conftest.py       <- shared fixtures
```

---

## Test Naming

`test_<what>_<condition>_<expected>` — the test name reads as a specification.

```
def test_score_below_threshold_returns_inactive(): ...
def test_total_with_empty_basket_returns_zero(): ...
def test_get_resource_unknown_id_returns_404(): ...
```

---

## Given / When / Then in Test Structure

Map acceptance criteria directly to test structure using comments:

```python
def test_history_endpoint_returns_correct_range():
    # Given: <entity> has 60 days of data in the DB
    # When:  GET /v1/<entities>/<id>/history?days=30
    # Then:  returns exactly 30 rows in descending order
    #   And: each row has the documented fields

    seed_history(entity_id="X", days=60)

    response = client.get("/v1/entities/X/history?days=30")

    assert response.status_code == 200
    rows = response.json()["data"]
    assert len(rows) == 30
    assert rows[0]["date"] > rows[-1]["date"]   # descending
```

---

## Fixtures (Shared Test State)

Define all shared fixtures in `conftest.py` (or your language's equivalent).

```python
import pytest

@pytest.fixture(scope="session")
def db_pool():
    pool = create_pool(TEST_DATABASE_URL)
    yield pool
    pool.close()

@pytest.fixture(autouse=True)
def clean_db(db_pool):
    """Truncate domain tables before each test for isolation."""
    with db_pool.acquire() as conn:
        conn.execute("TRUNCATE <list-domain-tables> RESTART IDENTITY CASCADE")
    yield

@pytest.fixture
def client(db_pool):
    """HTTP test client with the real DB pool injected."""
    from your_app.main import app
    return AsyncClient(app=app, base_url="http://test")
```

Data factory fixtures keep tests readable:

```python
@pytest.fixture
def make_user(db_pool):
    def _make(name="Test User", **kwargs):
        with db_pool.acquire() as conn:
            return conn.fetchval(
                "INSERT INTO users (name, ...) VALUES ($1, ...) RETURNING id",
                name, ...
            )
    return _make
```

---

## Unit Test Patterns

Pure functions need no fixtures — just call and assert:

```python
def test_score_below_threshold_is_inactive():
    # Given
    features = FeatureSnapshot(value=10)
    # When
    result = compute_score(features, threshold=20)
    # Then
    assert result.state == "inactive"

def test_score_with_no_data_returns_unavailable():
    features = FeatureSnapshot(value=None)
    result = compute_score(features)
    assert result.state == "unavailable"
    assert result.weight == 0.0
```

---

## Integration Test Patterns

```python
def test_get_resource_returns_detail(client, make_resource):
    # Given
    make_resource(id="abc", name="Example")
    # When
    response = client.get("/v1/resources/abc")
    # Then
    assert response.status_code == 200
    body = response.json()["data"]
    assert body["id"] == "abc"

def test_get_unknown_resource_returns_404(client):
    # Given: no resources in DB (clean_db fixture)
    response = client.get("/v1/resources/missing")
    assert response.status_code == 404
    assert response.json()["error"]["code"] == "RESOURCE_NOT_FOUND"
```

---

## What NOT to Mock

- **The real database** — always use a real test DB. Mock DB = false confidence. SQLite-as-substitute for Postgres = false confidence.
- **Your own pure functions** — don't mock code you control; test it directly.

**Do mock**:
- External HTTP APIs in unit tests — use a mocking library (`responses`, `nock`, `httpmock`, etc.)
- The system clock in time-sensitive tests — use a clock fixture (`freezegun`, `sinon`, etc.)

---

## Coverage Targets

- 80% per module minimum (CI gate)
- Every acceptance criterion has at least one test
- Every error path has a test
- Every config / env var has a test that confirms it is read correctly

Coverage is a floor, not a goal. 100% line coverage with no assertions teaches you nothing — write meaningful tests, then the coverage follows.

---

## Running Tests

The exact command depends on your language and test runner. Pattern:

```bash
# All tests
<test-runner>

# Fast unit tests only
<test-runner> tests/unit/

# Integration tests only
<test-runner> tests/integration/

# With coverage
<test-runner> --coverage
```

Wire the same command into the `make test` target so the local and CI commands are identical — see `Makefile`.
