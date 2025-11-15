import pytest
import tempfile
import os

from pyspark.sql import Row

from cubix_data_engineer_capstone.utils.databricks import write_file_to_volume


def test_write_file_to_volume_parquet(spark):
    """Test writing a DataFrame as Parquet format."""
    df = spark.createDataFrame([Row(id=1, name="John"), Row(id=2, name="Jane")])

    with tempfile.TemporaryDirectory() as tmpdir:
        path = os.path.join(tmpdir, "output.parquet")

        write_file_to_volume(df, path, "parquet")

        # Assert file created
        assert os.path.exists(path)
        # Assert something got written
        assert len(os.listdir(path)) > 0


def test_write_file_to_volume_csv(spark):
    """Test writing DataFrame as CSV with header option."""
    df = spark.createDataFrame([Row(id=1, name="Alice")])

    with tempfile.TemporaryDirectory() as tmpdir:
        path = os.path.join(tmpdir, "output_csv")

        write_file_to_volume(df, path, "csv")

        # Assert directory created and contains CSV file
        assert os.path.exists(path)
        assert any(f.endswith(".csv") for f in os.listdir(path))


def test_write_file_to_volume_invalid_format_raises(spark):
    """Test that invalid formats raise ValueError."""
    df = spark.createDataFrame([Row(id=1)])

    with tempfile.TemporaryDirectory() as tmpdir:
        with pytest.raises(ValueError, match="Invalid format: xlsx. Supported formats are: csv, parquet, delta."):
            write_file_to_volume(df, tmpdir, "xlsx")
