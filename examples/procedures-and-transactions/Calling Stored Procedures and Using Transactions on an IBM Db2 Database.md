# Overview

The `procedures-and-transactions` project demonstrates how to use the IBM Db2 client to call a stored procedure that returns an OUT parameter and a result set, and to group statements in a transaction that commits or rolls back.

# Prerequisite

* Run an IBM Db2 server and create a database. For local use, the Db2 Community Edition container works:

  ```shell
  docker run -d --name db2 --privileged -p 50000:50000 \
    -e LICENSE=accept -e DB2INST1_PASSWORD=<password> -e DBNAME=TESTDB icr.io/db2_community/db2:12.1.2.0
  ```

* Add the connection details to the `Config.toml` file.

* The IBM JDBC driver is not bundled with the connector. The `Ballerina.toml` file of the project declares it as a platform dependency, and Ballerina downloads it from Maven Central on the first build.

# Run the example

To run the example, move into the `procedures-and-transactions` project and execute the command below.

```shell
bal run
```

It will build the `procedures-and-transactions` Ballerina project and then run it.

# Output of the example

This gives the following output when running this project. The first lines appear only when the objects the example drops do not exist yet.

```shell
Nothing to drop: Error while executing SQL query: DROP PROCEDURE ACCOUNTS_ABOVE. "DB2INST1.ACCOUNTS_ABOVE" is an undefined name.. SQLCODE=-204, SQLSTATE=42704, DRIVER=4.38.7.
Nothing to drop: Error while executing SQL query: DROP TABLE ACCOUNT. "DB2INST1.ACCOUNT" is an undefined name.. SQLCODE=-204, SQLSTATE=42704, DRIVER=4.38.7.
Account: {"ID":1,"OWNER":"Ann","BALANCE":500.00}
Total balance above 100: 500.00
Transferred 50.00 from account 1 to 2
Transfer rolled back: Error while executing SQL query: UPDATE ACCOUNT SET BALANCE = BALANCE -  ?  WHERE ID =  ? . The requested operation is not allowed because a row does not satisfy the check constraint "DB2INST1.ACCOUNT.SQL261130030746600".. SQLCODE=-545, SQLSTATE=23513, DRIVER=4.38.7.
{"ID":1,"OWNER":"Ann","BALANCE":450.00}
{"ID":2,"OWNER":"Bob","BALANCE":130.00}
{"ID":3,"OWNER":"Cara","BALANCE":20.00}
```
