# Overview

The `basic-operations` project demonstrates how to use the IBM Db2 client to create a table, insert rows one at a time and in a batch, query, update and delete them, and read the SQLSTATE and SQLCODE of a database error.

# Prerequisite

* Run an IBM Db2 server and create a database. For local use, the Db2 Community Edition container works:

  ```shell
  docker run -d --name db2 --privileged -p 50000:50000 \
    -e LICENSE=accept -e DB2INST1_PASSWORD=<password> -e DBNAME=TESTDB icr.io/db2_community/db2:12.1.2.0
  ```

* Add the connection details to the `Config.toml` file.

* The IBM JDBC driver is not bundled with the connector. The `Ballerina.toml` file of the project declares it as a platform dependency, and Ballerina downloads it from Maven Central on the first build.

# Run the example

To run the example, move into the `basic-operations` project and execute the command below.

```shell
bal run
```

It will build the `basic-operations` Ballerina project and then run it.

# Output of the example

This gives the following output when running this project. The first lines appear only when the objects the example drops do not exist yet.

```shell
Nothing to drop: Error while executing SQL query: DROP TABLE PRODUCT. "DB2INST1.PRODUCT" is an undefined name.. SQLCODE=-204, SQLSTATE=42704, DRIVER=4.38.7.
Inserted product with ID: 1
Batch inserted rows: 3
{"id":2,"name":"Pen","price":1.20,"stock":500}
{"id":4,"name":"Marker","price":2.35,"stock":300}
{"id":1,"name":"Notebook","price":4.50,"stock":120}
Total stock: 960
Updated rows: 1
Deleted rows: 1
Insert failed with SQLSTATE 23502, SQLCODE -407
```
