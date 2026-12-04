# Specification: Ballerina IBM Db2 Library

_Owners_: @RDPerera @daneshk  
_Reviewers_: @daneshk @niveathika  
_Created_: 2026/10/29  
_Updated_: 2026/12/01  
_Edition_: Swan Lake  

## Introduction

This is the specification for the IBM Db2 connector of the [Ballerina language](https://ballerina.io/), `ballerinax/ibm.db2`, which provides a client for IBM Db2 databases built on the `ballerina/sql` library.

This specification is the contract of the library. It defines the observable behaviour of the connector: the configuration it accepts, how it connects to the database, how it changes the default behaviour of the `ballerina/sql` library, the Db2-specific values it binds and reads, the errors it returns, and what it rejects at compile time. The behaviour that the connector takes unchanged from `ballerina/sql` is specified in the [SQL specification](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md) and is not repeated here. A behaviour of the implementation that differs from this specification is a bug in the implementation. A behaviour that this specification does not define is a gap in the specification, and is also reported as a bug. Signatures and per-symbol documentation are part of the [API documentation](https://central.ballerina.io/ballerinax/ibm.db2/latest), and complete programs are in the `examples` directory of the repository. Neither is repeated here.

The released versions of the specification can be found under the relevant GitHub tag. Changes to the specification follow the proposal process described in the [library development process](https://github.com/ballerina-platform/ballerina-library/blob/main/docs/library-development-process.md). If you have any feedback or suggestions about the library, start a discussion via a [GitHub issue](https://github.com/ballerina-platform/ballerina-library/issues) or in the [Discord server](https://discord.gg/ballerinalang).

### Notation

- The key words MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY and OPTIONAL are interpreted as described in [RFC 2119](https://www.rfc-editor.org/rfc/rfc2119) and [RFC 8174](https://www.rfc-editor.org/rfc/rfc8174) when, and only when, they appear in all capitals. Other statements of behaviour in the present tense are also normative.
- Examples, notes and the overview are informative.
- "SQL §*n*" refers to section *n* of the [SQL specification](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md), and links to it. A table row of the SQL specification is identified by the value of its first cell, as described in [SQL §17.1](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#171-description).
- _Implementation-defined_ behaviour is chosen and documented by the implementation; _unspecified_ behaviour must not be relied on. _Driver-defined_ behaviour is that of the IBM Data Server Driver for JDBC and SQLJ in use, and of the database server.
- Behaviour was checked with driver version 12.1.5.0 (4.38) against Db2 12.1 for Linux, UNIX and Windows.

## Contents

- [1. Overview](#1-overview)
- [2. Terminology](#2-terminology)
- [3. Client](#3-client)
    - [3.1. Description](#31-description)
    - [3.2. Configuration](#32-configuration)
    - [3.3. Driver](#33-driver)
    - [3.4. Connection URL](#34-connection-url)
    - [3.5. Operations](#35-operations)
    - [3.6. Compile-time validation](#36-compile-time-validation)
    - [3.7. Errors](#37-errors)
    - [3.8. Interactions](#38-interactions)
- [4. Connection options](#4-connection-options)
    - [4.1. Description](#41-description)
    - [4.2. Configuration](#42-configuration)
    - [4.3. Security mechanisms](#43-security-mechanisms)
    - [4.4. Driver properties](#44-driver-properties)
    - [4.5. XA data source](#45-xa-data-source)
    - [4.6. Compile-time validation](#46-compile-time-validation)
    - [4.7. Errors](#47-errors)
    - [4.8. Interactions](#48-interactions)
- [5. SSL/TLS](#5-ssltls)
    - [5.1. Description](#51-description)
    - [5.2. Configuration](#52-configuration)
    - [5.3. Behaviour](#53-behaviour)
    - [5.4. Errors](#54-errors)
- [6. Parameter binding](#6-parameter-binding)
    - [6.1. Description](#61-description)
    - [6.2. Nil parameters](#62-nil-parameters)
    - [6.3. Basic types](#63-basic-types)
    - [6.4. Time values](#64-time-values)
    - [6.5. Arrays](#65-arrays)
    - [6.6. Typed values](#66-typed-values)
    - [6.7. Parameter types](#67-parameter-types)
    - [6.8. Errors](#68-errors)
- [7. Result mapping](#7-result-mapping)
    - [7.1. Description](#71-description)
    - [7.2. Result conversion](#72-result-conversion)
    - [7.3. Db2 column types](#73-db2-column-types)
    - [7.4. Errors](#74-errors)
- [8. Execute and batch execute](#8-execute-and-batch-execute)
    - [8.1. Description](#81-description)
    - [8.2. Generated keys](#82-generated-keys)
    - [8.3. Batch failure](#83-batch-failure)
    - [8.4. Statements](#84-statements)
    - [8.5. Errors](#85-errors)
- [9. Stored procedure calls](#9-stored-procedure-calls)
    - [9.1. Description](#91-description)
    - [9.2. Behaviour](#92-behaviour)
    - [9.3. OUT parameter classes](#93-out-parameter-classes)
    - [9.4. Errors](#94-errors)
- [10. Connector contract](#10-connector-contract)
    - [10.1. Description](#101-description)
    - [10.2. Obligations](#102-obligations)
    - [10.3. Override points](#103-override-points)
- [11. Observability](#11-observability)
    - [11.1. Description](#111-description)
    - [11.2. Metric tags](#112-metric-tags)
- [12. Security considerations](#12-security-considerations)
- [References](#references)

## 1. Overview

The `db2:Client` class includes `sql:Client`. It connects to an IBM Db2 database through the IBM Data Server Driver for JDBC and SQLJ and a connection pool of the `ballerina/sql` library, and executes the operations of `sql:Client` (`query`, `queryRow`, `execute`, `batchExecute`, `call` and `close`) as specified in the SQL specification. This specification states how the client is configured, how its configuration becomes a connection URL and driver properties, and where its behaviour differs from the default behaviour of the SQL specification: `()` is bound as a typed null, SQL arrays are not bound, `time` values that carry a time zone are stored as UTC because Db2 for Linux, UNIX and Windows has no zoned types, `DECFLOAT` and `XML` values have conversions of their own, generated keys are not requested for batches, and binary and XML OUT parameters have classes of their own.

The client is specified for Db2 for Linux, UNIX and Windows. The same driver connects to Db2 for z/OS and Db2 for i; the behaviour of the connector on those servers is driver-defined.

## 2. Terminology

The terms of [SQL §2](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#2-terminology) apply. In addition:

| Term | Meaning |
|---|---|
| Driver | The IBM Data Server Driver for JDBC and SQLJ (JCC), type 4, on the program's class path. |
| Driver property | A property of the driver, set by the connector from its configuration or given in `properties` ([§4.4](#44-driver-properties)). |
| SQLCODE | The integer with which the database or the driver reports the outcome of a statement. It is the `errorCode` of an `sql:DatabaseError`. |
| SQLSTATE | The five-character code with which the database classifies the outcome of a statement. It is the `sqlState` of an `sql:DatabaseError`. |
| Wall clock time | The date and time fields of a `TIMESTAMP` value as stored, which have no time zone. |
| Instant | A `time:Utc` value, or a `time:Civil` value that has a `utcOffset`. |

## 3. Client

### 3.1. Description

`db2:Client` is a client of an IBM Db2 database. Its initializer builds a connection URL and driver properties from its parameters and creates the client through the `sql` library ([SQL §3.3.1](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#331-creation)).

### 3.2. Configuration

The initializer takes the following parameters.

| Parameter | Type | Default | Meaning |
|---|---|---|---|
| `host` | `string` | `"localhost"` | Host name or IP address of the database server. Placed in the URL as given ([§3.4](#34-connection-url)). |
| `user` | `string?` | `()` | User ID. `()` means no user is given to the driver. There is no default user, because Db2 has no user that exists on every platform. |
| `password` | `string?` | `()` | Password. `()` means no password is given to the driver. |
| `database` | `string?` | `()` | Name of the database, or the location name for Db2 for z/OS. A value is REQUIRED: see [§3.4](#34-connection-url) rule 1 for `()` and blank values. |
| `port` | `int` | `50000` | Port of the database server, placed in the URL as given. |
| `options` | `db2:Options?` | `()` | Connection options ([§4](#4-connection-options)). |
| `connectionPool` | `sql:ConnectionPool?` | `()` | Pool configuration ([SQL §4](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#4-connection-pool)). `()` means the global pool configuration ([SQL §4.5](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#45-global-pool-configuration)). |

> **Note:** `database` has the type `string?` and a default although a value is required, because it follows defaultable parameters and the parameters keep the order of the other Ballerina SQL clients, in which the database is optional. A Db2 connection is always made to a named database.

### 3.3. Driver

1. The connector does not contain the driver. The program MUST provide it by adding the driver as a platform dependency, either from Maven Central (`com.ibm.db2:jcc`) or as a `db2jcc4.jar` file of a Db2 installation.
2. When `useXADatasource` is `false`, the connector gives no data source class name, so the driver is found from the URL ([SQL §4.7](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#47-pool-creation) step 5). When it is `true`, the connector gives a data source class name ([§4.5](#45-xa-data-source)).
3. If the driver is not on the class path, the initializer returns an `sql:ApplicationError` ([SQL §4.10](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#410-errors)).

### 3.4. Connection URL

The connector builds the URL as follows:

1. If `database` is `()`, or is empty after leading and trailing white space is removed, the initializer returns an `sql:ApplicationError` whose message starts with `A database name is required`. No pool is selected or created, and the server is not contacted.
2. Otherwise the URL is `jdbc:db2://<host>:<port>/<database>`, where `<host>` and `<database>` are `host` and `database` as given, and `<port>` is the decimal representation of `port`.
3. The connector does not validate, escape or encode `host` or `database`; they are inserted into the URL as given and MUST be trusted input ([§12](#12-security-considerations)).

The URL and the driver options map ([§4.4](#44-driver-properties)) are the pool key of the client. With `ballerina/sql` 1.19.0, which this release uses, `user` and `password` are not part of the pool key ([§3.8](#38-interactions)).

### 3.5. Operations

1. `query`, `queryRow`, `execute`, `batchExecute`, `call` and `close` behave as specified in [SQL §3](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#3-client) and [SQL §8](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#8-query) to [SQL §13](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#13-transactions), with the connector's binding ([§6](#6-parameter-binding)), result conversion ([§7](#7-result-mapping)), execution behaviour ([§8](#8-execute-and-batch-execute)) and procedure call behaviour ([§9](#9-stored-procedure-calls)).
2. The client requests generated keys for `execute` and does not request them for `batchExecute` ([§8.2](#82-generated-keys)). The connector does not offer the `sql:GeneratedKeysMode` option of [SQL §10.4](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#104-generated-keys) rule 7.
3. One operation sends one statement. SQL text that holds a second statement after a semicolon results in an `sql:DatabaseError`, and no part of it is executed.

### 3.6. Compile-time validation

The `ballerinax/ibm.db2` compiler plugin checks each `new` expression whose type is `db2:Client`. It checks the `connectionPool` argument when it is a mapping constructor. For each field whose value is a numeric literal, optionally preceded by a unary `-`, it reports the following diagnostics, and [SQL §4.9](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#49-compile-time-validation) rules 1 and 2 apply.

| Code | Field | Condition | Kind |
|---|---|---|---|
| `SQL_101` | `maxOpenConnections` | value less than `1` | error |
| `SQL_102` | `minIdleConnections` | value less than `0` | error |
| `SQL_103` | `maxConnectionLifeTime` | value less than `30` | error |

1. Fields given through a spread or through a variable are not checked. Nothing else makes the build fail.
2. The `options` argument is checked as specified in [§4.6](#46-compile-time-validation).

The runtime checks of [SQL §4.7](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#47-pool-creation) step 3 still apply to values the plugin does not check.

### 3.7. Errors

| Condition | Error |
|---|---|
| `database` is `()` or blank | `sql:ApplicationError`, returned by the initializer without contacting the server |
| The driver is not on the class path | `sql:ApplicationError`, returned by the initializer |
| The first connection cannot be opened, including an unreachable host, an unknown database, failed authentication and a failed TLS handshake | As specified in [SQL §4.10](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#410-errors): an `sql:ApplicationError` when `initializationFailTimeout` is greater than `0`, otherwise an `sql:DatabaseError` |
| Any other failure | As specified in [SQL §15](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#15-errors) |

The message of an error returned by the initializer does not contain `password`.

### 3.8. Interactions

- A client given no `connectionPool` uses the global pool configuration, so it shares a pool with the other such clients whose URL and driver options map are equal ([SQL §4.6](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#46-pool-selection)). Clients given the same `sql:ConnectionPool` value share a pool in the same way, and clients given separately constructed `sql:ConnectionPool` values never share one, also when the values are equal.
- `options` are part of the pool key through the driver options map ([§4.4](#44-driver-properties)): two clients that differ only in `options` use different pools.
- With `ballerina/sql` 1.19.0, `user` and `password` are not part of the pool key. A client whose URL and driver options map equal those of an active pool of its pool configuration uses that pool: its initializer does not open a connection or check its `user` and `password`, and its operations run with the user of the client that created the pool ([§12](#12-security-considerations)). [SQL §4.6](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#46-pool-selection) rule 6 states the behaviour of later versions of the library.

### 3.9. Example: Client creation

```ballerina
import ballerinax/ibm.db2;

# Creates a client of the `SALES` database with a pool of at most five connections.
function createSalesClient(string password) returns db2:Client|error {
    return new ("db.example.com", "app", password, "SALES", 50000, connectionPool = {maxOpenConnections: 5});
}
```

The URL is `jdbc:db2://db.example.com:50000/SALES` ([§3.4](#34-connection-url) rule 2), the only driver properties are those of [§4.4](#44-driver-properties) rule 1 because `options` is `()`, and the client gets a pool of its own because its pool configuration is written inline ([SQL §4.6](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#46-pool-selection)).

## 4. Connection options

### 4.1. Description

`db2:Options` configures the connection to the database. The connector converts it to driver properties.

### 4.2. Configuration

`db2:Options` is a closed record. Time values are in seconds.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `secureSocket` | `db2:SecureSocket` | absent | TLS configuration ([§5](#5-ssltls)). Present means the connection uses TLS; absent means it is not encrypted by TLS. |
| `currentSchema` | `string` | absent | Schema with which the database resolves unqualified object names. Absent or `""` sets nothing, and the database uses the user ID. |
| `securityMechanism` | `db2:SecurityMechanism` | absent | How the user is authenticated ([§4.3](#43-security-mechanisms)). Absent sets nothing, and the mechanism is driver-defined. |
| `loginTimeout` | `decimal` | absent | Maximum time to establish and authenticate one connection. Absent, `0` or a negative value sets nothing, so the driver default applies. |
| `socketTimeout` | `decimal` | absent | Maximum time to wait for a reply of the database on a connection (the socket read timeout). It does not bound the time to connect or to send a request. Absent, `0` or a negative value sets nothing, so there is no limit. |
| `queryTimeout` | `decimal` | absent | Maximum time a statement may run. Absent, `0` or a negative value sets nothing, so there is no limit. |
| `clientProgramName` | `string` | absent | Application name reported to the database. Absent sets nothing, and the name is driver-defined. |
| `useXADatasource` | `boolean` | `false` | When `true`, the XA data source class is used ([§4.5](#45-xa-data-source)). |
| `properties` | `map<string\|int\|boolean>` | absent | Driver properties, by the property names of the driver ([§4.4](#44-driver-properties) rule 4). |

### 4.3. Security mechanisms

`db2:SecurityMechanism` is an enumeration. Each member sets the driver property `securityMechanism` to the stated value.

| Member | Driver value | Meaning |
|---|---|---|
| `CLEAR_TEXT_PASSWORD` | `3` | The user ID and the password are sent without encryption by the mechanism. |
| `ENCRYPTED_PASSWORD` | `7` | The password is encrypted. The user ID is not. |
| `ENCRYPTED_USER_AND_PASSWORD` | `9` | The user ID and the password are encrypted. |
| `KERBEROS` | `11` | The user is authenticated with Kerberos. |
| `ENCRYPTED_USER_PASSWORD_AND_DATA` | `13` | The user ID, the password and the security-sensitive data are encrypted. |
| `TLS_CLIENT_CERTIFICATE` | `18` | The user is authenticated with the client certificate of `key` ([§5.2](#52-configuration)). |

The connector does not check that the mechanism fits the other options or the server. What `KERBEROS` and `TLS_CLIENT_CERTIFICATE` require of the runtime environment, and the outcome when the server does not accept a mechanism, are driver-defined.

### 4.4. Driver properties

1. The connector always sets the driver properties `retrieveMessagesFromServerOnGetMessage` to `true` and `allowNextOnExhaustedResultSet` to `1`, also when `options` is `()`. The first makes the message of a database error contain the message text of the database ([§8.5](#85-errors)). The second makes a `next` call on a stream whose last row has been read return `()` as [SQL §8.3](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#83-stream-lifecycle) states.
2. When `options` is given, the connector sets the following driver properties, in this order:

    | Field | Driver property | Value |
    |---|---|---|
    | `secureSocket` | The TLS properties of [§5.3](#53-behaviour) | |
    | `currentSchema` | `currentSchema` | The value, when it is not `""`. |
    | `securityMechanism` | `securityMechanism` | The driver value of [§4.3](#43-security-mechanisms). |
    | `loginTimeout` | `loginTimeout` | The time value of rule 3, when it is greater than `0`. |
    | `socketTimeout` | `blockingReadConnectionTimeout` | The time value of rule 3, when it is greater than `0`. |
    | `queryTimeout` | `commandTimeout` | The time value of rule 3, when it is greater than `0`. |
    | `clientProgramName` | `clientProgramName` | The value. |

3. A time value greater than `0` is rounded up to the next whole second, the resolution of the driver. For example, `0.2` is set as `1`.
4. Each entry of `properties` is then set as a driver property with its key and value. An entry whose key is a driver property of rules 1 and 2 replaces the value that rule set, except `allowNextOnExhaustedResultSet`: an entry with that key makes the initializer return an `sql:ApplicationError`, because result streams depend on the value of rule 1.
5. The connector gives the pool no property of its own. In particular, `loginTimeout` does not set the time an operation waits for a connection of the pool, which the `connectionTimeout` field of the pool configuration alone sets ([SQL §4.7](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#47-pool-creation)).

### 4.5. XA data source

1. When `useXADatasource` is `true`, the connector gives the data source class name `io.ballerina.lib.ibm.db2.datasource.Db2XADataSource`, a class of the connector that implements `javax.sql.XADataSource` and `javax.sql.DataSource` over the XA data source of the driver and accepts the URL of [§3.4](#34-connection-url).
2. When the Ballerina transaction manager is enabled, the pool is an XA pool ([SQL §4.8](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#48-xa-data-sources)), and transactions follow [SQL §13](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#13-transactions).
3. The clients of one distributed transaction MUST connect to different databases. An operation of a second client with `useXADatasource` `true` that connects to the same database in one transaction fails with an error whose message contains `XAER_DUPID`.

### 4.6. Compile-time validation

The compiler plugin checks a mapping constructor that is the `options` argument of a `db2:Client` `new` expression, or the initializer of a variable declaration whose type is `db2:Options`. For each field whose value is a numeric literal, optionally preceded by a unary `-`:

| Code | Field | Condition | Kind |
|---|---|---|---|
| `DB2_101` | `loginTimeout`, `socketTimeout`, `queryTimeout` | value less than `0` | error |

Rule 1 of [§3.6](#36-compile-time-validation) and [SQL §4.9](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#49-compile-time-validation) rules 1 and 2 apply.

### 4.7. Errors

The options are not validated at run time; a negative timeout that the plugin did not check sets nothing ([§4.2](#42-configuration)). A property or value that the driver rejects, in `properties` or derived from another field, makes the initializer return the `sql:ApplicationError` of [SQL §4.10](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#410-errors).

### 4.8. Interactions

- A statement that runs longer than `queryTimeout` is cancelled, and the operation returns an `sql:DatabaseError` with SQLCODE `-952` and SQLSTATE `57014`.
- A reply that takes longer than `socketTimeout` is a database error: the operation returns an `sql:DatabaseError` with SQLCODE `-4499` and SQLSTATE `08001` ([SQL §15.3](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#153-mapping)). Later operations of the client are not affected.
- The pool's `connectionTimeout` ([SQL §4.2](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#42-configuration)) bounds the time an operation waits for a connection, including the time to open and log in a new one. `loginTimeout` bounds each connection attempt of the driver.
- `currentSchema`, `securityMechanism`, the timeouts, `clientProgramName` and `properties` are part of the pool key ([§3.8](#38-interactions)).

## 5. SSL/TLS

### 5.1. Description

`db2:SecureSocket` makes the connection to the database use TLS, and configures the trust store, the key store, the protocol version and host name verification of the driver.

### 5.2. Configuration

`db2:SecureSocket` is a closed record.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `cert` | `crypto:TrustStore` | absent | Trust store holding the certificates that the server certificate is verified against. |
| `certFile` | `string` | absent | Path of a file with the certificate of the server or of the authority that signed it. |
| `key` | `crypto:KeyStore` | absent | Key store holding the client certificate and key, for client authentication. |
| `tlsVersion` | `string` | absent | TLS protocol version, by the names the driver accepts, for example `TLSv1.3`. Absent sets nothing, and the version is driver-defined. |
| `verifyHostName` | `boolean` | `true` | Whether the host name used to connect must match a name in the server certificate. |

When neither `cert` nor `certFile` is given, the trust store that the driver verifies the server certificate against is driver-defined.

### 5.3. Behaviour

1. When `secureSocket` is present, the connector sets the driver property `sslConnection` to `true`, also when `secureSocket` is `{}`. `port` MUST then be a port on which the database accepts TLS connections.
2. When `cert` is given, the connector sets `sslTrustStoreLocation` to its `path`, `sslTrustStorePassword` to its `password`, and `sslTrustStoreType` to the store type of rule 5.
3. When `certFile` is given, the connector sets `sslCertLocation` to it.
4. When `key` is given, the connector sets `sslKeyStoreLocation`, `sslKeyStorePassword` and `sslKeyStoreType` in the same way as rule 2.
5. The store type is derived from the first four bytes of the file at `path`: `JKS` for `FE ED FE ED`, `JCEKS` for `CE CE CE CE`, and `PKCS12` for any other content. When the file cannot be read by the initializer, the type is derived from the end of the `path`, compared without regard to letter case: `JKS` for `.jks`, and `PKCS12` for any other path.
6. When `tlsVersion` is given, the connector sets `sslVersion` to it.
7. The connector always sets `sslClientHostnameValidation`: to `BASIC` when `verifyHostName` is `true`, and to `OFF` when it is `false`. With `BASIC`, the driver fails the connection unless the host name matches the server certificate.
8. The trust store, key store and certificate files are loaded by the driver when a connection is opened, not when the initializer is called. The initializer reads only the first four bytes of a store, for rule 5, and does not report a file that it cannot read.

### 5.4. Errors

| Condition | Error |
|---|---|
| The TLS handshake fails, the server certificate cannot be verified, the host name does not match, or a store or certificate file cannot be read, while the pool opens its first connection | As specified in [SQL §4.10](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#410-errors): `sql:ApplicationError` when `initializationFailTimeout` is greater than `0`, otherwise `sql:DatabaseError`, returned by the initializer |
| The same failure while a later connection is opened during an operation | `sql:DatabaseError`, returned by the operation ([SQL §3.4](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#34-concurrency)) |
| A TLS connection to a port that accepts only connections without TLS | As the first row |

## 6. Parameter binding

### 6.1. Description

Parameters are bound as specified in [SQL §6](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#6-parameter-binding), except that the connector binds `()` as a typed null, rejects SQL arrays, non-finite `float` values and zoned times of day, stores instants as UTC with their full precision, and binds `xml` and national character large object values in the forms the driver accepts.

### 6.2. Nil parameters

1. `()` is bound as SQL `NULL` with the JDBC type `VARCHAR`, instead of the JDBC type `NULL` of [SQL §6.2](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#62-binding-procedure) rule 2.1, which the driver does not accept. The database converts the null to the type of the target, so `()` can be given for a nullable target of any type.
2. A typed value whose `value` is `()` is bound as [SQL §6.6](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#66-typed-values) states.

### 6.3. Basic types

The connector changes the following rows of [SQL §6.3](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#63-basic-types):

1. `float`: a `NaN` or infinite value is rejected with an `sql:DataError`, instead of being passed to the driver. `DOUBLE` and `REAL` have no such values, and the driver does not bind them for a `DECFLOAT` target. The typed values `sql:FloatValue`, `sql:RealValue` and `sql:DoubleValue`, and a `float` in an `sql:NumericValue` or `sql:DecimalValue`, are rejected in the same way.
2. `xml`: bound as an `SQLXML` value created from the XML serialization of the value.
3. `byte[]`: bound as [SQL §6.3](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#63-basic-types) states; it is not an SQL array.

The database converts a bound value to the type of the target. A value that the target cannot hold, or a `string` longer than a character target, results in an `sql:DatabaseError`. The length of `CHAR`, `VARCHAR` and `CLOB` targets is counted in bytes of the database code page, and that of `GRAPHIC`, `VARGRAPHIC` and `DBCLOB` targets in double-byte code units.

### 6.4. Time values

The connector changes the following rules of [SQL §6.4](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#64-time-types):

1. A `time:TimeOfDay` with `utcOffset` is rejected with an `sql:TypeMismatchError`, because the driver does not support `TIME_WITH_TIMEZONE` ([SQL §6.4](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#64-time-types) rule 2.3).
2. A `time:Civil` with `utcOffset` is bound as `TIMESTAMP` whose date and time fields are the UTC date and time of the instant, instead of `TIMESTAMP_WITH_TIMEZONE` ([SQL §6.4](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#64-time-types) rule 3.3). The fraction of the second is kept to nanoseconds.
3. A `time:Utc` value is bound as `TIMESTAMP` whose date and time fields are the UTC date and time of the instant, with nanosecond precision, instead of the millisecond precision of [SQL §6.4](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#64-time-types) rule 4.
4. A `string` in an `sql:TimestampValue` or `sql:DateTimeValue` is parsed by the connector, instead of being passed to the driver as a string ([SQL §6.6](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#66-typed-values) rule 7.2). The forms `yyyy-mm-dd hh:mm:ss[.f…]`, `yyyy-mm-ddThh:mm:ss[.f…]` and `yyyy-mm-dd-hh.mm.ss[.f…]` are bound as `TIMESTAMP`. A `string` in an `sql:TimeValue` in the form `hh:mm:ss` or `hh.mm.ss` is bound as `TIME`. A string in another form is passed to the driver as a string.
5. `TIME` has no fractional seconds: the database discards the fraction of a `time:TimeOfDay`. `TIMESTAMP(p)` keeps *p* fractional digits, and the database discards further digits without an error.

Rules 2 and 3 apply to the values in `sql:DateTimeValue` and `sql:TimestampValue` as well. An instant bound by rule 2 or 3 and read back as `time:Utc` ([§7.2](#72-result-conversion) rule 3) is the same instant, when the column keeps its fractional digits.

### 6.5. Arrays

The connector changes the following rows and rules of [SQL §6](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#6-parameter-binding), because the driver does not bind SQL arrays:

1. Every array parameter of [SQL §6.5](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#65-arrays) (`string?[]`, `int?[]`, `boolean?[]`, `float?[]`, `decimal?[]` and `byte[]?[]`) is rejected with an `sql:UnsupportedTypeError`, instead of being bound as an SQL `ARRAY`.
2. Every typed array value of [SQL §6.7](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#67-typed-array-values) and the deprecated `sql:ArrayValue` ([SQL §6.8](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#68-deprecated-array-value)) are rejected with an `sql:UnsupportedTypeError`.
3. The statement is not executed, as specified in [SQL §6.2](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#62-binding-procedure) rule 3.

### 6.6. Typed values

The connector changes the following rows of [SQL §6.6](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#66-typed-values):

1. `sql:NClobValue`: bound as `CLOB`, because the driver creates no `NCLOB`.

The binding of every other typed value is that of [SQL §6.6](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#66-typed-values), with the changes of [§6.3](#63-basic-types) and [§6.4](#64-time-values).

### 6.7. Parameter types

The database MUST be able to derive the type of every parameter from the statement. A parameter in a position that gives it no type, such as a select list item, results in an `sql:DatabaseError` with SQLSTATE `42610`; the statement gives the type with a `CAST`.

### 6.8. Errors

| Condition | Error |
|---|---|
| An array parameter, a typed array value or an `sql:ArrayValue` | `sql:UnsupportedTypeError`, returned |
| A `NaN` or infinite `float` | `sql:DataError`, returned |
| A `time:TimeOfDay` with `utcOffset` | `sql:TypeMismatchError`, returned |
| A parameter whose type the database cannot derive | `sql:DatabaseError` with SQLSTATE `42610`, returned |
| A value the target cannot hold | `sql:DatabaseError`, returned |
| Any other binding failure | As specified in [SQL §6.9](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#69-errors) |

The errors of the first three rows are returned without sending the statement to the database.

### 6.9. Example: Instants and nil

```ballerina
import ballerina/sql;
import ballerina/time;
import ballerinax/ibm.db2;

# Records when an order was shipped; `note` is optional.
function markShipped(db2:Client db, int id, time:Utc shippedAt, string? note) returns sql:ExecutionResult|sql:Error {
    return db->execute(`UPDATE orders SET shipped_at = ${shippedAt}, note = ${note} WHERE id = ${id}`);
}
```

For `shipped_at TIMESTAMP(9)`, the instant `2026-12-01T10:20:30.123456789Z` is stored as the wall clock time `2026-12-01 10:20:30.123456789` on every host ([§6.4](#64-time-values) rule 3). When `note` is `()`, it is bound as a typed null and the column is set to `NULL` ([§6.2](#62-nil-parameters) rule 1).

## 7. Result mapping

### 7.1. Description

Results are mapped as specified in [SQL §7](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#7-result-mapping). This section states the connector's result conversion, which changes the conversion of some JDBC types, and the JDBC types that the driver reports for Db2 column types, which select the rows of [SQL §7.6](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#76-column-conversion) and [SQL §7.7](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#77-unmatched-columns) that apply.

### 7.2. Result conversion

1. The connector supplies its own result conversion and an `sql:CustomResultIterator`, `db2:CustomResultIterator`, so its conversion applies to the rows of `query` streams, to `queryRow`, to the `queryResult` streams of `call`, and to OUT and INOUT parameters ([SQL §17.5](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#175-interactions)).
2. `DECFLOAT`, which the driver reports as the JDBC type `OTHER`, is converted as follows; its default type of [SQL §7.7](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#77-unmatched-columns) is `decimal`, instead of the `string` of "any other JDBC type":

    | Target type | Conversion |
    |---|---|
    | `decimal`, `anydata` | The exact decimal value. For `Infinity`, `-Infinity`, `NaN` and `sNaN`: an `anydata` target gets the name as a `string`, and a `decimal` target results in an `sql:DataError` that names the column. |
    | `float` | The nearest 64-bit floating-point value; `Infinity`, `-Infinity` and `NaN` for the special values. |
    | `int` | The integer part of the value, truncated towards zero. |
    | `string` | The string the driver returns, such as `12.5` or `NaN`. |

3. `TIMESTAMP`: the connector changes the following rows of [SQL §7.6](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#76-column-conversion):
    1. `time:Utc`: the wall clock time taken as a UTC date and time, with nanosecond precision, instead of millisecond precision.
    2. `int`: milliseconds from the epoch to the wall clock time taken as a UTC date and time, as [SQL §7.6](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#76-column-conversion) rule 5 states.
    3. For every target type, at most nine fractional digits are read. The tenth to twelfth digits of a `TIMESTAMP(10)` to `TIMESTAMP(12)` value are discarded, also for a `string` target; a statement reads them by casting the column to `VARCHAR`.
4. `SQLXML` to `xml`: the XML value parsed from its serialization. A `string` target results in an `sql:TypeMismatchError`, as [SQL §7.6](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#76-column-conversion) states; a statement reads the serialization with `XMLSERIALIZE`.
5. `BINARY`, `VARBINARY` and `LONGVARBINARY` OUT and INOUT values are read as bytes ([§9.3](#93-out-parameter-classes)).
6. A `BOOLEAN` OUT value that is `NULL` is read as `()`, not as `false`.

### 7.3. Db2 column types

The driver reports the following JDBC types for Db2 column types; the conversion of each is the [SQL §7.6](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#76-column-conversion) row of that JDBC type with the changes of [§7.2](#72-result-conversion), and the default type of a column of an open record is the [SQL §7.7](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#77-unmatched-columns) row.

| Db2 type | JDBC type | Notes |
|---|---|---|
| `SMALLINT`, `INTEGER`, `BIGINT` | `SMALLINT`, `INTEGER`, `BIGINT` | |
| `DECIMAL`, `NUMERIC` | `DECIMAL` | |
| `DECFLOAT(16)`, `DECFLOAT(34)` | `OTHER` | [§7.2](#72-result-conversion) rule 2. |
| `REAL`, `DOUBLE` | `REAL`, `DOUBLE` | |
| `CHAR`, `VARCHAR` | `CHAR`, `VARCHAR` | A `CHAR` value is padded with spaces to the length of the column. |
| `GRAPHIC`, `VARGRAPHIC` | `NCHAR`, `NVARCHAR` | A `GRAPHIC` value is padded with spaces to the length of the column. |
| `CLOB`, `DBCLOB` | `CLOB`, `NCLOB` | |
| `BINARY`, `VARBINARY`, `CHAR FOR BIT DATA`, `VARCHAR FOR BIT DATA` | `BINARY`, `VARBINARY` | |
| `BLOB` | `BLOB` | |
| `BOOLEAN` | `BOOLEAN` | |
| `DATE` | `DATE` | |
| `TIME` | `TIME` | No fractional seconds. |
| `TIMESTAMP(p)` | `TIMESTAMP` | [§7.2](#72-result-conversion) rule 3. A column declared without *p* is `TIMESTAMP(6)`. |
| `XML` | `SQLXML` | Read as `xml` by default ([§7.2](#72-result-conversion) rule 4). |

The JDBC type reported for a Db2 type is driver-defined; the table states it for driver version 12.1.5.0.

### 7.4. Errors

| Condition | Error |
|---|---|
| A `DECFLOAT` value `Infinity`, `-Infinity`, `NaN` or `sNaN` into a `decimal` target | `sql:DataError` |
| An `XML` column into a `string` target | `sql:TypeMismatchError` |
| Any other failure | As specified in [SQL §7.8](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#78-errors) |

These errors are delivered as [SQL §7.8](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#78-errors) states.

### 7.5. Example: Db2 column types

```ballerina
import ballerina/sql;
import ballerina/time;
import ballerinax/ibm.db2;

type Quote record {|
    int id;
    decimal rate;
    time:Utc quotedAt;
    xml terms;
|};

# Reads the quote with the given ID.
function getQuote(db2:Client db, int id) returns Quote|sql:Error {
    return db->queryRow(`SELECT id, rate, quoted_at AS quotedAt, terms FROM quotes WHERE id = ${id}`);
}
```

For a table with `id INTEGER`, `rate DECFLOAT(34)`, `quoted_at TIMESTAMP(9)` and `terms XML`, `rate` is read as the exact `decimal` ([§7.2](#72-result-conversion) rule 2), `quotedAt` as the instant whose UTC date and time is the stored wall clock time ([§7.2](#72-result-conversion) rule 3.1), and `terms` as an `xml` value ([§7.2](#72-result-conversion) rule 4). The alias is needed because column matching does not ignore the underscore of `quoted_at` ([SQL §7.3](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#73-column-matching)).

## 8. Execute and batch execute

### 8.1. Description

`execute` and `batchExecute` behave as specified in [SQL §10](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#10-execute) and [SQL §11](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#11-batch-execute). This section states the connector's generated-keys choice and the Db2-specific outcomes.

### 8.2. Generated keys

1. The client requests generated keys for `execute`, so `lastInsertId` is set as specified in [SQL §10.4](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#104-generated-keys): for an `INSERT` into a table with an identity column, it is the generated value.
2. The client does not request generated keys for `batchExecute`, because the driver reports none for a batch. `lastInsertId` is `()` in every result of a batch ([SQL §11.3](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#113-results) rule 3).

### 8.3. Batch failure

The driver-defined outcomes of [SQL §11.4](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#114-failure) are as follows.

1. When a statement of a chunk fails, the database continues with the remaining statements of the chunk. The `executionResults` of the `sql:BatchExecuteError` hold one entry for each statement of the failing chunk: `affectedRowCount` is `sql:EXECUTION_FAILED` (`-3`) for a statement that failed and the update count for one that succeeded.
2. Outside a transaction, the statements of the failing chunk that succeeded stay committed.
3. The `errorCode` of the `sql:BatchExecuteError` is `-4229`, the code with which the driver reports a batch failure, and its `sqlState` is `()`. The SQLCODE of each failed statement is not part of the error.
4. When the driver property `atomicMultiRowInsert` is set to `1` through `properties` ([§4.4](#44-driver-properties) rule 4), a chunk of `INSERT` statements succeeds or fails as a whole: on a failure, every entry of the chunk is `sql:EXECUTION_FAILED` and no row of the chunk is inserted.

### 8.4. Statements

1. `affectedRowCount` is `0` for a DDL statement.
2. A function is not called with `execute`; it is invoked in a query, for example with a `VALUES` statement.

### 8.5. Errors

| Condition | Error |
|---|---|
| A statement of a chunk fails | `sql:BatchExecuteError` with `errorCode` `-4229` ([§8.3](#83-batch-failure)) |
| Any other failure | As specified in [SQL §10](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#10-execute), [SQL §11.5](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#115-errors) and [SQL §15](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#15-errors) |

The message of an `sql:DatabaseError` reported by the database contains the message text of the database for the SQLCODE, in addition to the SQLCODE and the SQLSTATE ([§4.4](#44-driver-properties) rule 1), for example `"DB2INST1.ORDERS" is an undefined name.. SQLCODE=-204, SQLSTATE=42704`. The rest of the message text is _unspecified_.

## 9. Stored procedure calls

### 9.1. Description

Procedures are called as specified in [SQL §12](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#12-stored-procedure-calls). This section states the Db2-specific outcomes and the connector's OUT parameter classes.

### 9.2. Behaviour

1. A procedure is called with `` `CALL name(...)` `` or `` `{call name(...)}` `` ([SQL §12.3](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#123-call-execution)). The function form `` `{${ret} = call name(...)}` `` does not call a function: the database looks for a procedure of that name, and `call` returns an `sql:DatabaseError`. A function is invoked in a query.
2. The value of an OUT or INOUT parameter can be read before the result sets of the call are consumed ([SQL §12.6](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#126-reading-out-and-inout-parameters)).
3. An `sql:InOutParameter` whose IN value is `()` is registered as `VARCHAR`, instead of the JDBC type `NULL` of [SQL §12.5](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#125-out-and-inout-parameter-registration), and its value is read as a `string`. A typed value whose `value` is `()`, such as `new sql:DecimalValue()`, keeps its type.
4. An `sql:InOutParameter` whose IN value is an `xml` value is bound as a `string` holding the XML serialization and registered as `VARCHAR`, instead of `SQLXML`, and its value is read as a `string`.
5. An `sql:InOutParameter` whose IN value is a `string` in an `sql:TimestampValue`, `sql:DateTimeValue` or `sql:TimeValue` is bound as [§6.4](#64-time-values) rule 4 states, so that the type it is bound as equals the type it is registered with, which the driver requires.
6. `sql:CursorOutParameter` ([SQL §12.8](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#128-cursor-parameters)) is not specified for this connector; its behaviour is driver-defined.
7. The registration of the other OUT and INOUT parameters and the conversion of their values are those of [SQL §12.5](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#125-out-and-inout-parameter-registration) and [SQL §12.7](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#127-out-parameter-type-mapping), with the connector's result conversion ([§7.2](#72-result-conversion)) and the OUT parameter classes of [§9.3](#93-out-parameter-classes).

### 9.3. OUT parameter classes

| Class | Registered as | Target types of `get` |
|---|---|---|
| `db2:BinaryOutParameter` | `BINARY` | `byte[]`: the bytes. |
| `db2:VarBinaryOutParameter` | `VARBINARY` | `byte[]`: the bytes. |
| `db2:BlobOutParameter` | `BLOB` | `byte[]`: the full content. |
| `db2:XmlOutParameter` | `SQLXML` | `xml`: the parsed value; `string`: the XML serialization. |

1. `sql:BinaryOutParameter`, `sql:VarBinaryOutParameter` and `sql:BlobOutParameter` make `call` return an `sql:DataError` whose message names the class of this module to use, and the statement is not executed. The `sql` library converts the values of its own classes as character values, and the driver returns hexadecimal digits for a binary value read that way.
2. The value of a `db2:XmlOutParameter` can be read any number of times, as [SQL §12.6](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#126-reading-out-and-inout-parameters) states, although the driver allows an XML value to be read once.
3. A `DECFLOAT` OUT parameter is read with `sql:DecimalOutParameter`, and with `sql:DoubleOutParameter` or `sql:VarcharOutParameter` when its value can be `Infinity` or `NaN`.
4. The `get` method of each class follows [SQL §12.6](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#126-reading-out-and-inout-parameters).

### 9.4. Errors

| Condition | Error |
|---|---|
| The function form of a call | `sql:DatabaseError`, returned by `call` |
| An `sql` binary OUT parameter class of [§9.3](#93-out-parameter-classes) rule 1 | `sql:DataError`, returned by `call` |
| A procedure that does not exist, or arguments that match no procedure | `sql:DatabaseError`, returned by `call` |
| A procedure that signals an SQLSTATE | `sql:DatabaseError` with that SQLSTATE, returned by `call` |
| Any other failure | As specified in [SQL §12.10](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#1210-errors) |

### 9.5. Example: Binary and XML OUT parameters

```ballerina
import ballerina/sql;
import ballerinax/ibm.db2;

type Report record {|
    xml summary;
    byte[] digest;
|};

# Calls the procedure `dept_report`, which returns an XML summary and a digest of it.
function getReport(db2:Client db, string dept) returns Report|sql:Error {
    db2:XmlOutParameter summary = new;
    db2:VarBinaryOutParameter digest = new;
    sql:ProcedureCallResult callResult = check db->call(`CALL dept_report(${dept}, ${summary}, ${digest})`);
    Report|sql:Error report = {summary: check summary.get(), digest: check digest.get()};
    check callResult.close();
    return report;
}
```

`summary` is registered as `SQLXML` and `digest` as `VARBINARY` ([§9.3](#93-out-parameter-classes)). The values are read before the `sql:ProcedureCallResult` is closed ([SQL §12.6](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#126-reading-out-and-inout-parameters) rule 3). Passing an `sql:VarBinaryOutParameter` for `digest` makes `call` return an `sql:DataError` ([§9.3](#93-out-parameter-classes) rule 1).

## 10. Connector contract

### 10.1. Description

This section states how the connector meets the connector obligations of [SQL §17.2](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#172-connector-obligations), and lists the override points of [SQL §17.4](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#174-override-points) that it uses.

### 10.2. Obligations

| [SQL §17.2](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#172-connector-obligations) rule | How the connector meets it |
|---|---|
| 1 | `db2:Client` includes `sql:Client` and delegates every operation to the library ([§3.5](#35-operations)). |
| 2 | It gives the URL of [§3.4](#34-connection-url), the user and password, the data source class name of [§4.5](#45-xa-data-source) when `useXADatasource` is `true`, the driver properties of [§4.4](#44-driver-properties) and the pool configuration. |
| 3 | When `connectionPool` is `()`, it gives `sql:getGlobalConnectionPool()`. |
| 4 | Generated keys are requested for `execute` and not for `batchExecute`; the connector offers no `sql:GeneratedKeysMode` option ([§8.2](#82-generated-keys)). |
| 5 | The connector has no check of its own for an empty array of query templates; the check of [SQL §11.2](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#112-behaviour) rule 2 applies. |
| 6 | The connector defines no typed value class. The OUT parameter classes `db2:BinaryOutParameter`, `db2:VarBinaryOutParameter`, `db2:BlobOutParameter` and `db2:XmlOutParameter` have names that end with `OutParameter`. The connector defines no INOUT parameter class. |
| 7 | The connector provides no `sql:SchemaClient`. |
| 8 | The override points are listed in [§10.3](#103-override-points). |

### 10.3. Override points

| [SQL §17.4](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#174-override-points) area | Used | Delta |
|---|---|---|
| Binding of basic types, `time` values and arrays | Yes | `float`, `xml` ([§6.3](#63-basic-types)); `time` values ([§6.4](#64-time-values)); arrays rejected with `sql:UnsupportedTypeError` ([§6.5](#65-arrays)). |
| Binding of typed values | Yes | `sql:NClobValue` ([§6.6](#66-typed-values)); string forms of date and time values ([§6.4](#64-time-values) rule 4); typed array values rejected ([§6.5](#65-arrays) rule 2). |
| Connector-defined typed values | No | |
| Record parameters | No | |
| Nil parameters | Yes | Bound with the JDBC type `VARCHAR` ([§6.2](#62-nil-parameters)); an INOUT parameter whose IN value is `()` is registered as `VARCHAR` ([§9.2](#92-behaviour) rule 3). |
| OUT parameter registration | Yes | The connector's OUT parameter classes, and the rejection of three `sql` classes ([§9.3](#93-out-parameter-classes)); `xml` INOUT values ([§9.2](#92-behaviour) rule 4). |
| Result conversion | Yes | [§7.2](#72-result-conversion). |
| OUT and INOUT values | Yes | [§9.3](#93-out-parameter-classes); binary, XML and `BOOLEAN` values ([§7.2](#72-result-conversion) rules 4 to 6). |
| Result iteration | Yes | `db2:CustomResultIterator`, which applies the connector's result conversion; its `getNextQueryResult` behaves as [SQL §12.4.2](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#1242-moving-to-the-next-result). |
| Pool properties | No | [§4.4](#44-driver-properties) rule 5. |
| Metric tags | Yes | [§11.2](#112-metric-tags). |
| Data source | Yes | `Db2XADataSource` when `useXADatasource` is `true` ([§4.5](#45-xa-data-source)); otherwise the driver of the URL. |

## 11. Observability

### 11.1. Description

The pool metrics of [SQL §16](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#16-observability) apply. The connector adds the metric tags of [SQL §16.4](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#164-tags) rule 3.

### 11.2. Metric tags

| Tag | Value | Present |
|---|---|---|
| `db_host` | `host`, as given to the initializer | Always |
| `db_port` | `port` as a decimal integer, as given to the initializer | Always |
| `db_name` | `database`, as given to the initializer | Always |

## 12. Security considerations

1. The security considerations of [SQL §18](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#18-security-considerations) apply, except that with `ballerina/sql` 1.19.0 `user` and `password` are not part of the pool key ([§3.8](#38-interactions)): a client can use a pool that another client opened with other credentials, without its own credentials being checked. A program that connects to one database as different users MUST give each user a separate `sql:ConnectionPool` value. [SQL §4.6](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#46-pool-selection) rule 6 and [SQL §18](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md#18-security-considerations) rule 2 state the behaviour of later versions of the library.
2. Without `secureSocket`, the connection is not encrypted by TLS: the SQL text, the parameters and the results are sent in clear text. TLS is used only when `secureSocket` is configured, the minimum-configuration convention of Ballerina clients.
3. When `securityMechanism` is absent, the mechanism is driver-defined, and on a connection without TLS the user ID and the password can be sent in clear text. To protect them, a program gives `secureSocket` or an encrypted member of `db2:SecurityMechanism`. `CLEAR_TEXT_PASSWORD` protects the credentials only together with `secureSocket`.
4. With `secureSocket`, the server certificate is verified, and the host name is matched against it by default ([§5.3](#53-behaviour) rule 7). `verifyHostName` `false` makes the client accept a certificate that a trusted authority issued for another server.
5. `host` and `database` are placed in the URL without validation or escaping, so they MUST be trusted input: a value that contains URL syntax can change the server, the database or the driver properties of the connection ([§3.4](#34-connection-url) rule 3).
6. `properties` is passed to the driver without validation and replaces the properties that the other fields set ([§4.4](#44-driver-properties) rule 4), including the TLS and security mechanism properties. Only `allowNextOnExhaustedResultSet` is rejected.
7. The store passwords and `password` are passed to the driver; they do not appear in the metric tags ([§11.2](#112-metric-tags)), but `host` and `database` do.

## References

- [SQL specification](https://github.com/ballerina-platform/module-ballerina-sql/blob/master/docs/spec/spec.md)
- [IBM Data Server Driver for JDBC and SQLJ properties](https://www.ibm.com/docs/en/db2/12.1.x?topic=information-data-server-driver-jdbc-sqlj-properties)
- [Db2 SQL data types](https://www.ibm.com/docs/en/db2/12.1.x?topic=elements-data-types)
- [RFC 2119: Key words for use in RFCs to Indicate Requirement Levels](https://www.rfc-editor.org/rfc/rfc2119)
- [RFC 8174: Ambiguity of Uppercase vs Lowercase in RFC 2119 Key Words](https://www.rfc-editor.org/rfc/rfc8174)
