// Copyright (c) 2026, WSO2 LLC. (https://www.wso2.com).
//
// WSO2 LLC. licenses this file to you under the Apache License,
// Version 2.0 (the "License"); you may not use this file except
// in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing,
// software distributed under the License is distributed on an
// "AS IS" BASIS, WITHOUT WARRANTIES OR CONDITIONS OF ANY
// KIND, either express or implied. See the License for the
// specific language governing permissions and limitations
// under the License.

import ballerina/crypto;
import ballerina/jballerina.java;
import ballerina/sql;

# Advanced Db2 connection options.
#
# + secureSocket - SSL/TLS configuration. When provided, the connection is encrypted using TLS
# + currentSchema - Default schema used to resolve unqualified object names (sets the `CURRENT SCHEMA` special register)
# + securityMechanism - DRDA security mechanism used to authenticate the user
# + loginTimeout - Maximum time in seconds to wait for a connection to be established and authenticated
#                  (0 means no timeout). The driver takes whole seconds, so a fraction is rounded up: `0.2` is `1`
# + socketTimeout - Maximum time in seconds to wait for a reply from the server on an established connection
#                   (0 means no timeout). This is the socket read timeout: it does not limit the time to connect,
#                   which `loginTimeout` covers, or the time to send a request. A fraction is rounded up to the
#                   next whole second
# + queryTimeout - Maximum time in seconds a statement is allowed to run before it is cancelled (0 means no timeout).
#                  A fraction is rounded up to the next whole second
# + clientProgramName - Application name reported to the server (visible in `MON_GET_CONNECTION` and `db2 list applications`)
# + useXADatasource - Enable XA transactions
# + properties - Additional IBM Data Server Driver for JDBC (JCC) properties, such as client reroute or IAM settings.
#                These are passed to the driver as-is and override the values derived from the other options,
#                including `retrieveMessagesFromServerOnGetMessage`, which the client sets to `true` so that
#                errors carry the message text of the database. `allowNextOnExhaustedResultSet` is the one
#                exception: result streams depend on it, so setting it here is an `sql:ApplicationError`
public type Options record {|
    SecureSocket secureSocket?;
    string currentSchema?;
    SecurityMechanism securityMechanism?;
    decimal loginTimeout?;
    decimal socketTimeout?;
    decimal queryTimeout?;
    string clientProgramName?;
    boolean useXADatasource = false;
    map<string|int|boolean> properties?;
|};

# SSL/TLS configuration used to connect to a Db2 server.
#
# + cert - Truststore holding the certificate of the CA that signed the Db2 server certificate. The store type
#          (PKCS12, JKS or JCEKS) of this and of `key` is detected from the content of the file, so any file
#          name can be used
# + certFile - Path to a PEM or ARM file with the server (or CA) certificate. Used instead of `cert`
# + key - Keystore holding the client certificate and private key. Required for TLS client certificate authentication
# + tlsVersion - TLS protocol version to use (e.g., `TLSv1.3`). The JVM default is used when not provided
# + verifyHostName - Validate that the host name used to connect matches a name in the server certificate.
#                    Disable only for test servers whose certificate does not name the host
public type SecureSocket record {|
    crypto:TrustStore cert?;
    string certFile?;
    crypto:KeyStore key?;
    string tlsVersion?;
    boolean verifyHostName = true;
|};

# DRDA security mechanisms supported by the Db2 client.
public enum SecurityMechanism {
    # User ID and password are sent in clear text (rely on TLS for confidentiality)
    CLEAR_TEXT_PASSWORD = "CLEAR_TEXT_PASSWORD",
    # Only the password is encrypted
    ENCRYPTED_PASSWORD = "ENCRYPTED_PASSWORD",
    # User ID and password are encrypted
    ENCRYPTED_USER_AND_PASSWORD = "ENCRYPTED_USER_AND_PASSWORD",
    # User ID, password and the security-sensitive data are encrypted
    ENCRYPTED_USER_PASSWORD_AND_DATA = "ENCRYPTED_USER_PASSWORD_AND_DATA",
    # Kerberos authentication
    KERBEROS = "KERBEROS",
    # Authentication using the client certificate in `SecureSocket.key`
    TLS_CLIENT_CERTIFICATE = "TLS_CLIENT_CERTIFICATE"
}

# Represents a `BINARY` or `CHAR FOR BIT DATA` OUT parameter of a stored procedure. Use it instead of
# `sql:BinaryOutParameter`, which cannot read the bytes returned by the Db2 driver.
public isolated distinct class BinaryOutParameter {
    *sql:OutParameter;

    # Parses the returned binary value to a Ballerina value.
    #
    # + typeDesc - The `typedesc` of the type to which the result needs to be returned
    # + return - The result in the `typeDesc` type, or an `sql:Error`
    public isolated function get(typedesc<anydata> typeDesc = <>) returns typeDesc|sql:Error = @java:Method {
        'class: "io.ballerina.lib.ibm.db2.nativeimpl.OutParameterProcessorUtils",
        name: "getOutParameterValue"
    } external;
}

# Represents a `VARBINARY` or `VARCHAR FOR BIT DATA` OUT parameter of a stored procedure. Use it instead of
# `sql:VarBinaryOutParameter`, which cannot read the bytes returned by the Db2 driver.
public isolated distinct class VarBinaryOutParameter {
    *sql:OutParameter;

    # Parses the returned binary value to a Ballerina value.
    #
    # + typeDesc - The `typedesc` of the type to which the result needs to be returned
    # + return - The result in the `typeDesc` type, or an `sql:Error`
    public isolated function get(typedesc<anydata> typeDesc = <>) returns typeDesc|sql:Error = @java:Method {
        'class: "io.ballerina.lib.ibm.db2.nativeimpl.OutParameterProcessorUtils",
        name: "getOutParameterValue"
    } external;
}

# Represents an `XML` OUT parameter of a stored procedure. Use it instead of `sql:XMLOutParameter` to read the
# value as `xml`.
public isolated distinct class XmlOutParameter {
    *sql:OutParameter;

    # Parses the returned XML document to a Ballerina value.
    #
    # + typeDesc - The `typedesc` of the type to which the result needs to be returned
    # + return - The result in the `typeDesc` type, or an `sql:Error`
    public isolated function get(typedesc<anydata> typeDesc = <>) returns typeDesc|sql:Error = @java:Method {
        'class: "io.ballerina.lib.ibm.db2.nativeimpl.OutParameterProcessorUtils",
        name: "getOutParameterValue"
    } external;
}

# Represents a `BLOB` OUT parameter of a stored procedure. Use it instead of `sql:BlobOutParameter`, which
# cannot read the bytes returned by the Db2 driver.
public isolated distinct class BlobOutParameter {
    *sql:OutParameter;

    # Parses the returned binary value to a Ballerina value.
    #
    # + typeDesc - The `typedesc` of the type to which the result needs to be returned
    # + return - The result in the `typeDesc` type, or an `sql:Error`
    public isolated function get(typedesc<anydata> typeDesc = <>) returns typeDesc|sql:Error = @java:Method {
        'class: "io.ballerina.lib.ibm.db2.nativeimpl.OutParameterProcessorUtils",
        name: "getOutParameterValue"
    } external;
}
