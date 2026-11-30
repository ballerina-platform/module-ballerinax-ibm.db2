# Specification: Ballerina IBM Db2 Library

_Owners_: @RDPerera @daneshk  
_Reviewers_: @daneshk @niveathika  
_Created_: 2026/10/29  
_Updated_: 2026/11/30  
_Edition_: Swan Lake  

## Introduction

This is the specification for the IBM Db2 library of the [Ballerina language](https://ballerina.io/), which provides a client to access and manipulate the data stored in an IBM Db2 database.

This specification is the contract of the library. It defines the observable behaviour of the library: the configuration it accepts, how it maps values between Ballerina and Db2, the errors it returns, and what it rejects at compile time. A behaviour of the implementation that differs from this specification is a bug in the implementation. A behaviour that this specification does not define is a gap in the specification, and is also reported as a bug. Signatures and per-symbol documentation are part of the [API documentation](https://central.ballerina.io/ballerinax/ibm.db2/latest), and usage examples are part of the package documentation and the `examples` directory of the repository. Neither is repeated here.

The library is built on the Ballerina SQL library. Behaviour that the [SQL library specification](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md) defines for every SQL client applies to this library unless this specification states a difference, and is not repeated here.

The released versions of the specification can be found under the relevant GitHub tag. Changes to the specification follow the proposal process described in the [library development process](https://github.com/ballerina-platform/ballerina-library/blob/main/docs/library-development-process.md). If you have any feedback or suggestions about the library, start a discussion via a [GitHub issue](https://github.com/ballerina-platform/ballerina-library/issues) or in the [Discord server](https://discord.gg/ballerinalang).

### Notation

The key words MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY and OPTIONAL in this document are to be interpreted as described in [RFC 2119](https://www.rfc-editor.org/rfc/rfc2119) and [RFC 8174](https://www.rfc-editor.org/rfc/rfc8174) when, and only when, they appear in all capitals. Sentences that state behaviour in the present tense are also normative. Examples, notes and the overview are informative. Behaviour marked as _unspecified_ MUST NOT be relied upon. Behaviour marked as _driver-defined_ is decided by the driver and the server, and is described in their documentation.

Durations are in seconds unless stated otherwise. Types are written without the `db2:` prefix when they belong to this library, and with their prefix when they belong to another library, e.g. `sql:Error`. In configuration tables, the default of a required field is written as `Required` and the default of an optional field as `absent`.

## Contents

- [1. Overview](#1-overview)
- [2. Terminology](#2-terminology)
- [3. Client](#3-client)
    - [3.1. Description](#31-description)
    - [3.2. Configuration](#32-configuration)
    - [3.3. Initialization](#33-initialization)
    - [3.4. Closing](#34-closing)
    - [3.5. Errors](#35-errors)
- [4. Connection options](#4-connection-options)
    - [4.1. Description](#41-description)
    - [4.2. Configuration](#42-configuration)
        - [4.2.1. Options](#421-options)
        - [4.2.2. SecureSocket](#422-securesocket)
        - [4.2.3. SecurityMechanism](#423-securitymechanism)
    - [4.3. Behaviour](#43-behaviour)
    - [4.4. Compile-time validation](#44-compile-time-validation)
    - [4.5. Errors](#45-errors)
- [5. Connection pool](#5-connection-pool)
    - [5.1. Description](#51-description)
    - [5.2. Configuration](#52-configuration)
    - [5.3. Pool sharing](#53-pool-sharing)
    - [5.4. Compile-time validation](#54-compile-time-validation)
- [6. Reading values](#6-reading-values)
    - [6.1. Description](#61-description)
    - [6.2. Type mapping](#62-type-mapping)
    - [6.3. Behaviour](#63-behaviour)
    - [6.4. Errors](#64-errors)
- [7. Parameters](#7-parameters)
    - [7.1. Description](#71-description)
    - [7.2. Behaviour](#72-behaviour)
    - [7.3. Errors](#73-errors)
- [8. Queries](#8-queries)
    - [8.1. Description](#81-description)
    - [8.2. Behaviour](#82-behaviour)
    - [8.3. Errors](#83-errors)
- [9. Statement execution](#9-statement-execution)
    - [9.1. Description](#91-description)
    - [9.2. Single statements](#92-single-statements)
    - [9.3. Batches](#93-batches)
    - [9.4. Errors](#94-errors)
- [10. Stored procedures](#10-stored-procedures)
    - [10.1. Description](#101-description)
    - [10.2. Behaviour](#102-behaviour)
    - [10.3. OUT parameters](#103-out-parameters)
    - [10.4. INOUT parameters](#104-inout-parameters)
    - [10.5. Errors](#105-errors)
- [11. Transactions](#11-transactions)
    - [11.1. Description](#111-description)
    - [11.2. Behaviour](#112-behaviour)
    - [11.3. Errors](#113-errors)
- [12. Errors](#12-errors)
- [13. Observability](#13-observability)
- [14. Security considerations](#14-security-considerations)
- [References](#references)

## 1. Overview

The library provides a `Client` that connects to an IBM Db2 server and runs SQL on it. The client works with Db2 for Linux, UNIX and Windows, and is designed to work with Db2 for z/OS and Db2 for i through the same driver.

The client offers the operations of every Ballerina SQL client: `query` and `queryRow` to read rows, `execute` and `batchExecute` to change data and run other statements, `call` to run stored procedures, and `close`. SQL is passed as an `sql:ParameterizedQuery`, a backtick template whose interpolations become parameters of the statement.

The client talks to the server through the IBM Data Server Driver for JDBC and SQLJ. The driver is not part of the library package. An application adds it as a platform dependency of its own.

## 2. Terminology

| Term | Meaning |
|---|---|
| Server | The Db2 database server the client connects to. |
| Driver | The IBM Data Server Driver for JDBC and SQLJ (JCC), type 4, that the application supplies. |
| SQLCODE | The integer code with which the server or the driver reports the outcome of a statement. A negative value is an error. |
| SQLSTATE | The five-character code with which the server classifies the outcome of a statement. |
| Parameter | A value interpolated into an `sql:ParameterizedQuery`. It is sent to the server separately from the SQL text. |
| Typed null | A null that is sent to the server together with an SQL type. |
| Wall clock time | The date and time fields of a `TIMESTAMP` value as stored, without a time zone. |
| Instant | A point in time that is independent of a time zone: a `time:Utc` value, or a `time:Civil` value that has a `utcOffset`. |
| Pool configuration | The `sql:ConnectionPool` value a client is created with, or the global pool configuration when none is given. |

## 3. Client

### 3.1. Description

A `Client` represents a pool of connections to one database of one server.

### 3.2. Configuration

The `Client` `init` method takes the following parameters.

| Parameter | Type | Default | Meaning |
|---|---|---|---|
| `host` | `string` | `"localhost"` | Host name or IP address of the server. |
| `user` | `string?` | `()` | User ID. With `()`, no user ID is passed to the driver. There is no default user, because Db2 has no user that exists on every platform. |
| `password` | `string?` | `()` | Password of the user. With `()`, no password is passed to the driver. |
| `database` | `string?` | `()` | Name of the database, or the location name for Db2 for z/OS. A value is REQUIRED: `()`, an empty string and a string of only white space are rejected as described in [3.3. Initialization](#33-initialization). |
| `port` | `int` | `50000` | Port of the server. |
| `options` | `Options?` | `()` | Connection options, as defined in [4. Connection options](#4-connection-options). With `()`, no option is set. |
| `connectionPool` | `sql:ConnectionPool?` | `()` | Pool configuration, as defined in [5. Connection pool](#5-connection-pool). With `()`, the global pool configuration is used. |

> **Note:** `database` is typed `string?` with a default although a value is required, because it follows defaultable parameters, and the parameters keep the order used by the other Ballerina SQL clients.

### 3.3. Initialization

The `init` method runs the following steps.

1. If `database` is `()` or is empty after leading and trailing white space is removed, `init` returns an `sql:ApplicationError` and does not contact the server.
2. The client derives the driver properties from `options`, as defined in [4.3. Behaviour](#43-behaviour).
3. The client selects a connection pool for the connection URL `jdbc:db2://<host>:<port>/<database>`, as defined in [5.3. Pool sharing](#53-pool-sharing).
4. If step 3 creates a pool, the pool opens a connection to the server. If that fails, `init` returns an `sql:ApplicationError`.
5. Otherwise `init` returns `()`.

When step 3 selects an existing pool, `init` does not open a connection and does not validate `user` and `password`.

### 3.4. Closing

1. The `close` method releases the client's use of its pool. The pool is closed when no other client uses it.
2. After `close` returns, every operation on the client returns an `sql:ApplicationError`.
3. Calling `close` on a closed client returns `()`.

### 3.5. Errors

| Condition | Error | Server contacted |
|---|---|---|
| `database` is `()`, empty or only white space | `sql:ApplicationError` | No |
| The server cannot be reached, or `loginTimeout` expires | `sql:ApplicationError` | Yes |
| The server rejects the user ID or password, or the database does not exist | `sql:ApplicationError` | Yes |
| A value in `Options.properties` is not accepted by the driver | `sql:ApplicationError` | No |
| An operation is invoked on a closed client | `sql:ApplicationError` | No |

The message of an error returned by `init` does not contain the password.

## 4. Connection options

### 4.1. Description

The `Options` record configures the connection: encryption, authentication, the default schema, timeouts, the name reported to the server, distributed transactions, and any other property of the driver.

### 4.2. Configuration

#### 4.2.1. Options

| Field | Type | Default | Meaning |
|---|---|---|---|
| `secureSocket` | `SecureSocket` | absent | TLS configuration. When the field is present, even as an empty record, the connection uses TLS. When it is absent, the connection is not encrypted. |
| `currentSchema` | `string` | absent | Schema used to resolve unqualified object names. An empty string is treated as absent. When absent, the server uses the user ID as the schema. |
| `securityMechanism` | `SecurityMechanism` | absent | How the user is authenticated. When absent, the mechanism is driver-defined. |
| `loginTimeout` | `decimal` | absent | Maximum time to establish and authenticate a connection. When absent or `0`, the client sets no limit. |
| `socketTimeout` | `decimal` | absent | Maximum time to wait for a reply from the server on an established connection. When absent or `0`, the client sets no limit. |
| `queryTimeout` | `decimal` | absent | Maximum time a statement may run. When absent or `0`, the client sets no limit. |
| `clientProgramName` | `string` | absent | Application name reported to the server. When absent, the name is driver-defined. |
| `useXADatasource` | `boolean` | `false` | When `true`, the client can take part in distributed transactions, as defined in [11. Transactions](#11-transactions). |
| `properties` | `map<string\|int\|boolean>` | absent | Driver properties, by the property names of the driver. |

#### 4.2.2. SecureSocket

| Field | Type | Default | Meaning |
|---|---|---|---|
| `cert` | `crypto:TrustStore` | absent | Truststore with the certificate of the server or of the authority that signed it. A path that ends in `.jks`, in any letter case, is read as a JKS store. Any other path is read as a PKCS #12 store. |
| `certFile` | `string` | absent | Path of a file with the certificate of the server or of the authority that signed it. |
| `key` | `crypto:KeyStore` | absent | Keystore with the certificate and private key of the client. The store type is selected as for `cert`. |
| `tlsVersion` | `string` | absent | TLS protocol version, by the names the driver accepts, e.g. `TLSv1.3`. When absent, the version is driver-defined. |
| `verifyHostName` | `boolean` | `true` | When `true`, the connection fails unless the host name used to connect matches a name in the server certificate. When `false`, the host name is not checked. |

When neither `cert` nor `certFile` is present, the truststore used to validate the server certificate is driver-defined.

#### 4.2.3. SecurityMechanism

| Value | Meaning |
|---|---|
| `CLEAR_TEXT_PASSWORD` | The user ID and the password are sent without encryption by the mechanism. |
| `ENCRYPTED_PASSWORD` | The password is encrypted. The user ID is not. |
| `ENCRYPTED_USER_AND_PASSWORD` | The user ID and the password are encrypted. |
| `ENCRYPTED_USER_PASSWORD_AND_DATA` | The user ID, the password and the security-sensitive data are encrypted. |
| `KERBEROS` | The user is authenticated with Kerberos. |
| `TLS_CLIENT_CERTIFICATE` | The user is authenticated with the client certificate in `SecureSocket.key`. |

The requirements of `KERBEROS` and `TLS_CLIENT_CERTIFICATE` on the runtime environment and on the other options are driver-defined. The client does not validate them.

### 4.3. Behaviour

1. A timeout value greater than `0` is rounded up to the next whole second. For example, `0.2` is applied as `1`.
2. The client applies the fields of `Options` in the order of the table in [4.2.1. Options](#421-options), and applies `properties` last. A key in `properties` therefore overrides the value that another field sets for the same driver property. The driver properties that the fields set are listed in rule 3.
3. The fields set the following driver properties.

    | Field | Driver property |
    |---|---|
    | `secureSocket` | `sslConnection` |
    | `secureSocket.cert` | `sslTrustStoreLocation`, `sslTrustStorePassword`, `sslTrustStoreType` |
    | `secureSocket.certFile` | `sslCertLocation` |
    | `secureSocket.key` | `sslKeyStoreLocation`, `sslKeyStorePassword`, `sslKeyStoreType` |
    | `secureSocket.tlsVersion` | `sslVersion` |
    | `secureSocket.verifyHostName` | `sslClientHostnameValidation` |
    | `currentSchema` | `currentSchema` |
    | `securityMechanism` | `securityMechanism` |
    | `loginTimeout` | `loginTimeout` |
    | `socketTimeout` | `blockingReadConnectionTimeout` |
    | `queryTimeout` | `commandTimeout` |
    | `clientProgramName` | `clientProgramName` |

4. The client always sets the driver properties `retrieveMessagesFromServerOnGetMessage` and `allowNextOnExhaustedResultSet`, unless `properties` overrides them. Their effects are defined in [12. Errors](#12-errors) and [8.2. Behaviour](#82-behaviour).
5. `loginTimeout` limits the time to establish one connection. It does not limit how long an operation waits for a free connection of the pool. That wait is limited by the `connectionTimeout` field of the pool configuration.
6. When `queryTimeout` expires, the statement is cancelled and the operation returns an `sql:DatabaseError` with SQLCODE `-952` and SQLSTATE `57014`.
7. When `socketTimeout` expires, the operation returns an `sql:DatabaseError` with SQLCODE `-4499` and SQLSTATE `08001`. Later operations of the client are not affected.

### 4.4. Compile-time validation

The compiler plugin of the library reports the following conditions as errors when the value is a numeric literal.

| Code | Condition |
|---|---|
| `DB2_101` | `loginTimeout`, `socketTimeout` or `queryTimeout` is less than `0`. |

A negative timeout that is not a literal is not reported at compile time, and is treated as `0` at run time.

### 4.5. Errors

A value in `properties` that the driver does not accept results in an `sql:ApplicationError` from `init`. A failed TLS handshake, including a host name that does not match the server certificate, results in an `sql:ApplicationError` from `init`.

## 5. Connection pool

### 5.1. Description

Each client uses a pool of connections. The pool is created, sized and closed as defined in the [SQL library specification](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#21-connection-pool-handling).

### 5.2. Configuration

The fields of `sql:ConnectionPool`, their defaults and the configurable variables that set the global pool configuration are defined in the SQL library specification.

### 5.3. Pool sharing

1. Two clients share one pool when both of the following hold.
    - They have the same pool configuration: both are created without `connectionPool`, or both are created with the same `sql:ConnectionPool` value.
    - They have the same `host`, `port` and `database`, and their `options` result in the same driver properties.
2. Two `sql:ConnectionPool` values with equal fields that are constructed separately are different pool configurations. Clients created with them do not share a pool.
3. `user` and `password` are not compared. A client that is created with the pool configuration, `host`, `port`, `database` and options of an existing client uses the pool of that client, and its operations run with the user of the client that created the pool.
4. A shared pool is closed when the last client that uses it is closed.

For example, clients `a` and `b` share one pool, and client `c` has a pool of its own because its options differ:

```ballerina
Client a = check new ("db.example.com", "app", password, "SALES");
Client b = check new ("db.example.com", "app", password, "SALES");
Client c = check new ("db.example.com", "app", password, "SALES", options = {currentSchema: "ARCHIVE"});
```

### 5.4. Compile-time validation

The compiler plugin of the library reports the following conditions as errors when the value of the field in the `connectionPool` argument is a numeric literal.

| Code | Condition |
|---|---|
| `SQL_101` | `maxOpenConnections` is less than `1`. |
| `SQL_102` | `minIdleConnections` is less than `0`. |
| `SQL_103` | `maxConnectionLifeTime` is less than `30`. |

## 6. Reading values

### 6.1. Description

The values of result rows, of procedure result sets and of OUT parameters are converted from Db2 types to the Ballerina type the application asks for.

### 6.2. Type mapping

The following table lists the Ballerina type each Db2 type is read as when the expected type is `anydata`, as for a field of an open record that the application did not declare, and the other types it can be read as.

| Db2 type | Read as `anydata` | Other expected types |
|---|---|---|
| `SMALLINT`, `INTEGER`, `BIGINT` | `int` | |
| `DECIMAL`, `NUMERIC` | `decimal` | |
| `DECFLOAT(16)`, `DECFLOAT(34)` | `decimal` | `int`, `float`, `string` |
| `REAL`, `DOUBLE` | `float` | |
| `CHAR`, `VARCHAR`, `CLOB`, `GRAPHIC`, `VARGRAPHIC`, `DBCLOB` | `string` | |
| `BINARY`, `VARBINARY`, `BLOB`, `CHAR FOR BIT DATA`, `VARCHAR FOR BIT DATA` | `byte[]` | |
| `BOOLEAN` | `boolean` | `int`, `string` |
| `DATE` | `string` | `time:Date` |
| `TIME` | `string` | `time:TimeOfDay` |
| `TIMESTAMP(p)` | `string` | `time:Civil`, `time:Utc`, `int` |
| `XML` | `xml` | |

The conversions that the SQL library specification defines between other pairs of types also apply. The mapping applies to `queryRow`, to every row of a stream returned by `query`, and to the result sets of `call`. The types of OUT parameters are defined in [10.3. OUT parameters](#103-out-parameters).

### 6.3. Behaviour

1. A `NULL` is read as `()`. Reading a `NULL` into a type that does not include `()` returns an error, as defined in the SQL library specification.
2. `DECFLOAT`:
    - A finite value is read as `decimal` when the expected type is `anydata` or `decimal`.
    - A finite value read as `int` loses its fractional part.
    - `Infinity`, `-Infinity`, `NaN` and `sNaN` are read as a `string` when the expected type is `anydata`, and can be read as `float` or `string`. Reading one of them as `decimal` returns an `sql:DataError` that names the column.
3. `TIMESTAMP(p)`:
    - Read as `string`, the value has the form `2026-11-30 10:11:12.123456789`.
    - Read as `time:Civil`, the fields are the wall clock time. The `utcOffset` field is not set.
    - Read as `time:Utc`, the wall clock time is taken to be in UTC.
    - Read as `int`, the result is the number of milliseconds since the epoch, with the wall clock time taken to be in UTC.
    - At most nine fractional digits are returned for every expected type, including `string`. The tenth to twelfth digits of a `TIMESTAMP(10)` to `TIMESTAMP(12)` value are dropped.

    > **Note:** The time zone of the Java runtime does not affect the `time:Utc` and `int` results. The other Ballerina SQL clients use the time zone of the Java runtime for these types. The Db2 client uses UTC so that an instant stored by rule 5 of [7.2. Behaviour](#72-behaviour) is read back as the same instant on every host.

4. `TIME` has no fractional seconds. The `second` field of the `time:TimeOfDay` is a whole number.
5. `CHAR` and `GRAPHIC` values are returned padded with spaces to the length of the column.
6. `XML` is read as `xml` by parsing the serialized document. An `XML` column cannot be read as `string`. To read the serialized document, the query casts the column, e.g. with `XMLSERIALIZE`.
7. `BOOLEAN` read as `int` is `1` or `0`, and read as `string` is `true` or `false`.

### 6.4. Errors

A value that cannot be converted to the expected type returns an `sql:DataError` or an `sql:TypeMismatchError`, as defined in the SQL library specification.

## 7. Parameters

### 7.1. Description

A parameter of an `sql:ParameterizedQuery` is sent to the server as a value of a Db2 type that the client selects from the Ballerina value.

### 7.2. Behaviour

1. A parameter is never inserted into the SQL text. The characters of a `string` parameter, including quotes, semicolons and comment markers, do not change the statement.
2. `()` is sent as a typed null. It can be assigned to a nullable column of any type.
3. A typed value of the SQL library, such as `sql:DecimalValue` or `sql:TimestampValue`, is sent with its SQL type. A typed value without a value is sent as a typed null of that type.
4. Array values are rejected: a Ballerina array other than `byte[]`, and every `sql:ArrayValue` type, returns an `sql:DataError`. A `byte[]` is sent as a binary value.
5. Date and time values:
    - An instant is sent as its wall clock time in UTC, with up to nine fractional digits.
    - A `time:Civil` without a `utcOffset` is sent as its fields, unchanged.
    - A `time:TimeOfDay` with a `utcOffset` returns an `sql:DataError`.
    - The fractional seconds of a `time:TimeOfDay` are dropped.
    - A `string` in an `sql:TimestampValue`, `sql:DateTimeValue` or `sql:TimeValue` is accepted in the JDBC form `2024-02-29 10:11:12.5`, the ISO 8601 form `2024-02-29T10:11:12.5`, and the Db2 form `2024-02-29-10.11.12.500000`.
    - Fractional digits beyond the precision of the target `TIMESTAMP(p)` column are dropped by the server without an error.
6. A `float` that is `NaN` or infinite returns an `sql:DataError`.
7. An `xml` value is sent as its serialized document.
8. An `sql:NClobValue` is sent as a `CLOB`.
9. An `int` or `float` assigned to a `DECIMAL` column and a `decimal` assigned to a `DOUBLE` column are converted by the server. A `decimal` assigned to an integer column loses its fractional part.
10. The server must be able to derive the type of every parameter from the statement. When it cannot, the operation returns an `sql:DatabaseError` with SQLSTATE `42610`.

For example, the parameter of the following query has no type the server can derive, so the query needs a cast:

```ballerina
int value = check dbClient->queryRow(`SELECT CAST(${id} AS INTEGER) FROM SYSIBM.SYSDUMMY1`);
```

### 7.3. Errors

| Condition | Error |
|---|---|
| An array other than `byte[]`, or an `sql:ArrayValue` | `sql:DataError` |
| A `float` that is `NaN` or infinite | `sql:DataError` |
| A `time:TimeOfDay` with a `utcOffset` | `sql:DataError` |
| A value that does not fit the column, or that the server cannot convert to the type of the column | `sql:DatabaseError` |
| A parameter whose type the server cannot derive | `sql:DatabaseError` with SQLSTATE `42610` |

The errors in the first three rows are returned without sending the statement to the server.

## 8. Queries

### 8.1. Description

The `query` method returns the rows of a statement as a stream, and the `queryRow` method returns the first row or its single value.

### 8.2. Behaviour

1. `query` and `queryRow` follow the SQL library specification. The values of the rows are converted as defined in [6. Reading values](#6-reading-values).
2. A record field receives the column whose name equals the field name without regard to letter case, or the name given by the `sql:Column` annotation of the field. Underscores are significant: the column `CREATED_AT` does not match the field `createdAt`.
3. After the last row of a stream is read, further calls of `next` on the stream return `()`.
4. One call sends one statement. SQL text that holds a second statement after a semicolon is rejected by the server or the driver, and no part of it is executed.

### 8.3. Errors

| Condition | Error |
|---|---|
| `queryRow` selects no row | `sql:NoRowsError` |
| The server rejects the statement | `sql:DatabaseError` |
| A value cannot be converted to the expected type | As defined in [6.4. Errors](#64-errors) |

An error of `query` is returned by the first `next` call on the stream, not by `query`.

## 9. Statement execution

### 9.1. Description

The `execute` method runs one statement and the `batchExecute` method runs one statement once for each set of parameters.

### 9.2. Single statements

1. `affectedRowCount` of the result is the number of rows the statement changed. It is `0` for a statement that changed no row and for a data definition statement.
2. `lastInsertId` of the result is the value the server generated for the identity column of the inserted row, as an `int` or a `string`. It is `()` when the statement generated no value.

### 9.3. Batches

1. Every `sql:ParameterizedQuery` of a batch MUST have the same SQL text. They differ only in their parameters.
2. The result has one `sql:ExecutionResult` for each query, in the order of the queries.
3. `lastInsertId` is `()` in every result of a batch.
4. When a query of the batch fails, the server continues with the remaining queries. `batchExecute` then returns an `sql:BatchExecuteError` whose `executionResults` holds one result for each query: `affectedRowCount` is `-3` for a query that failed and the number of changed rows for a query that succeeded.
5. The changes of the queries that succeeded are kept, unless the batch runs in a transaction that is rolled back.
6. When the driver property `atomicMultiRowInsert` is set to `1` through `Options.properties`, a batch of `INSERT` statements succeeds or fails as a whole: on a failure, `affectedRowCount` is `-3` for every query and no row is inserted.

### 9.4. Errors

| Condition | Error |
|---|---|
| The server rejects the statement of `execute` | `sql:DatabaseError` |
| The array given to `batchExecute` is empty | `sql:ApplicationError` |
| The queries of a batch differ in their SQL text | `sql:ApplicationError` |
| At least one query of a batch fails | `sql:BatchExecuteError`, with `errorCode` `-4229` and no `sqlState` |

## 10. Stored procedures

### 10.1. Description

The `call` method runs a stored procedure and gives access to its result sets and to the values of its OUT and INOUT parameters.

### 10.2. Behaviour

1. A procedure is called with the `CALL` statement or with the JDBC escape `{CALL ...}`. A function cannot be called with `call`. It is invoked in a query, e.g. with a `VALUES` statement.
2. The result sets of the procedure are read as defined in the SQL library specification, with one row type for each result set. The values are converted as defined in [6. Reading values](#6-reading-values).
3. The value of an OUT or INOUT parameter MUST be read before the `sql:ProcedureCallResult` is closed. Reading it after `close` returns an `sql:Error`.

### 10.3. OUT parameters

1. The OUT parameter classes of the SQL library are used for every Db2 type except the ones in rule 2.
2. The library defines the following OUT parameter classes. They MUST be used for the listed Db2 types.

    | Class | Db2 types | `get` returns |
    |---|---|---|
    | `BinaryOutParameter` | `BINARY`, `CHAR FOR BIT DATA` | `byte[]` |
    | `VarBinaryOutParameter` | `VARBINARY`, `VARCHAR FOR BIT DATA` | `byte[]` |
    | `BlobOutParameter` | `BLOB` | `byte[]` |
    | `XmlOutParameter` | `XML` | `xml` or `string` |

3. Passing `sql:BinaryOutParameter`, `sql:VarBinaryOutParameter` or `sql:BlobOutParameter` to `call` returns an `sql:DataError` whose message names the class of rule 2 to use.
4. The value of an `XmlOutParameter` can be read more than once.
5. A `DECFLOAT` OUT parameter is read with `sql:DecimalOutParameter`. When its value can be `Infinity` or `NaN`, it is read with `sql:DoubleOutParameter` or `sql:VarcharOutParameter`.
6. A `NULL` value of a `BOOLEAN` OUT parameter is read as `()`, and not as `false`.

### 10.4. INOUT parameters

1. An `sql:InOutParameter` is registered with the SQL type of the value it is created with, and the returned value is read with that type.
2. An `sql:InOutParameter` created with `()` is registered as `VARCHAR`, and the returned value is read as a `string`. To keep the type, the parameter is created with a typed value that has no value, e.g. `new sql:DecimalValue()`.
3. An `sql:InOutParameter` created with an `xml` value is sent as a `string`, and the returned document is read as a `string`.

### 10.5. Errors

| Condition | Error |
|---|---|
| The procedure does not exist, or the arguments do not match its parameters | `sql:DatabaseError` |
| The procedure signals an SQLSTATE | `sql:DatabaseError` with that SQLSTATE |
| An `sql` OUT parameter class is used for a binary type | `sql:DataError` |
| A result set is read without a row type for it | `sql:Error` |

## 11. Transactions

### 11.1. Description

The operations of a client take part in the Ballerina transaction of the strand that invokes them.

### 11.2. Behaviour

1. Within a `transaction` statement, the operations of one client run on one connection and are committed or rolled back together.
2. A client created with `useXADatasource` set to `true` takes part in a distributed transaction with other transactional resources.
3. The clients of one distributed transaction MUST connect to different databases. Two clients with `useXADatasource` set to `true` that connect to the same database cannot be used in one transaction.
4. A procedure call and a batch take part in the transaction like any other operation. The changes of a batch whose queries partly failed are rolled back with the transaction.

### 11.3. Errors

Using two clients that connect to the same database in one distributed transaction fails with an error whose message contains `XAER_DUPID`.

## 12. Errors

1. Every error the library returns is an `sql:Error`, of the subtypes defined in the SQL library specification.
2. An error reported by the server or the driver while running a statement is an `sql:DatabaseError`. The `errorCode` field of its detail is the SQLCODE, and the `sqlState` field is the SQLSTATE, or `()` when the driver reports none.
3. The message of an `sql:DatabaseError` reported by the server contains the message text of the server for the SQLCODE, in addition to the SQLCODE and the SQLSTATE.
4. An error raised before a statement is sent, such as a parameter the client rejects, is an `sql:DataError` or an `sql:ApplicationError`, as stated in the section of the operation.

## 13. Observability

The client reports the connection pool metrics defined in the SQL library specification. It sets the following tags on the metrics of every pool it creates.

| Tag | Value |
|---|---|
| `db_host` | The `host` parameter. |
| `db_port` | The `port` parameter. |
| `db_name` | The `database` parameter. |

## 14. Security considerations

1. **Encryption is off by default.** A connection is encrypted only when `Options.secureSocket` is present. Without it, the SQL text, the parameters and the results are sent in clear text.
2. **Credentials on a connection without TLS.** When `securityMechanism` is absent, the mechanism is driver-defined, and the user ID and the password can be sent in clear text. To protect them, `secureSocket` or one of the encrypted values of `SecurityMechanism` MUST be set. `CLEAR_TEXT_PASSWORD` protects the credentials only together with `secureSocket`.
3. **Server identity.** With `secureSocket`, the server certificate is validated, and the host name is checked against it unless `verifyHostName` is `false`. Setting `verifyHostName` to `false` allows a server with any valid certificate to be accepted.
4. **Shared pools and credentials.** As defined in [5.3. Pool sharing](#53-pool-sharing), `user` and `password` are not compared when a pool is selected. An application that connects to one database as different users MUST give each user a pool of its own, with a separate `sql:ConnectionPool` value for each.
5. **SQL injection.** Parameters are sent separately from the SQL text, as defined in [7.2. Behaviour](#72-behaviour). SQL text that the application builds from untrusted input by other means, such as `sql:queryConcat` with text it formatted itself, is not protected.
6. **Error messages.** The message of an error returned by `init` does not contain the password. The message of an error of an operation contains the SQL text of the statement, with each parameter replaced by a marker, and the message of the server.
7. **Driver properties.** `Options.properties` is passed to the driver without validation and can override the security-relevant properties that the other fields set.

## References

- [SQL library specification](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md)
- [IBM Data Server Driver for JDBC and SQLJ properties](https://www.ibm.com/docs/en/db2/12.1.x?topic=information-data-server-driver-jdbc-sqlj-properties)
- [Db2 SQL data types](https://www.ibm.com/docs/en/db2/12.1.x?topic=elements-data-types)
- [RFC 2119](https://www.rfc-editor.org/rfc/rfc2119) and [RFC 8174](https://www.rfc-editor.org/rfc/rfc8174)
