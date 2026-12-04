/*
 * Copyright (c) 2026, WSO2 LLC. (https://www.wso2.com).
 *
 * WSO2 LLC. licenses this file to you under the Apache License,
 * Version 2.0 (the "License"); you may not use this file except
 * in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing,
 * software distributed under the License is distributed on an
 * "AS IS" BASIS, WITHOUT WARRANTIES OR CONDITIONS OF ANY
 * KIND, either express or implied. See the License for the
 * specific language governing permissions and limitations
 * under the License.
 */

package io.ballerina.lib.ibm.db2.utils;

import com.ibm.db2.jcc.DB2BaseDataSource;
import io.ballerina.lib.ibm.db2.Constants;
import io.ballerina.runtime.api.utils.StringUtils;
import io.ballerina.runtime.api.values.BDecimal;
import io.ballerina.runtime.api.values.BMap;
import io.ballerina.runtime.api.values.BString;

import java.io.IOException;
import java.io.InputStream;
import java.nio.ByteBuffer;
import java.nio.file.Files;
import java.nio.file.InvalidPathException;
import java.nio.file.Paths;
import java.util.Locale;

/**
 * Maps the Ballerina `db2:Options` record to IBM JCC driver properties.
 *
 * @since 1.0.0
 */
public final class Utils {

    private static final int JKS_MAGIC = 0xFEEDFEED;
    private static final int JCEKS_MAGIC = 0xCECECECE;

    private Utils() {
    }

    @SuppressWarnings("unchecked")
    public static void populateProperties(BMap<BString, Object> properties, BMap<BString, Object> options) {
        addSecureSocketOptions((BMap<BString, Object>) options.getMapValue(Constants.Options.SECURE_SOCKET),
                properties);

        BString currentSchema = options.getStringValue(Constants.Options.CURRENT_SCHEMA);
        if (currentSchema != null && !currentSchema.getValue().isEmpty()) {
            properties.put(Constants.DriverProps.CURRENT_SCHEMA, currentSchema);
        }
        BString securityMechanism = options.getStringValue(Constants.Options.SECURITY_MECHANISM);
        if (securityMechanism != null) {
            properties.put(Constants.DriverProps.SECURITY_MECHANISM,
                    (long) getSecurityMechanismCode(securityMechanism.getValue()));
        }
        long loginTimeout = getTimeoutInSeconds(options.get(Constants.Options.LOGIN_TIMEOUT));
        if (loginTimeout > 0) {
            properties.put(Constants.DriverProps.LOGIN_TIMEOUT, loginTimeout);
        }
        // `blockingReadConnectionTimeout` is the socket read timeout (SO_TIMEOUT) of an established connection.
        // Connecting is bounded by `loginTimeout`; the driver has no separate write timeout.
        long socketTimeout = getTimeoutInSeconds(options.get(Constants.Options.SOCKET_TIMEOUT));
        if (socketTimeout > 0) {
            properties.put(Constants.DriverProps.BLOCKING_READ_TIMEOUT, socketTimeout);
        }
        long queryTimeout = getTimeoutInSeconds(options.get(Constants.Options.QUERY_TIMEOUT));
        if (queryTimeout > 0) {
            properties.put(Constants.DriverProps.COMMAND_TIMEOUT, queryTimeout);
        }
        BString clientProgramName = options.getStringValue(Constants.Options.CLIENT_PROGRAM_NAME);
        if (clientProgramName != null) {
            properties.put(Constants.DriverProps.CLIENT_PROGRAM_NAME, clientProgramName);
        }

        BMap<BString, Object> extraProperties =
                (BMap<BString, Object>) options.getMapValue(Constants.Options.PROPERTIES);
        if (extraProperties != null) {
            for (BString key : extraProperties.getKeys()) {
                if (Constants.DriverProps.ALLOW_NEXT_ON_EXHAUSTED_RESULT_SET.equals(key)) {
                    // Result streams rely on this property to end without an error, so it cannot be changed.
                    throw new IllegalArgumentException("The driver property '" + key.getValue()
                            + "' is set by the client and cannot be changed through 'properties'.");
                }
                properties.put(key, extraProperties.get(key));
            }
        }
    }

    public static long getTimeoutInSeconds(Object seconds) {
        if (seconds instanceof BDecimal timeout) {
            double value = timeout.floatValue();
            if (value > 0) {
                // The JCC driver accepts whole seconds only. Round up so that sub-second values do not disable
                // the timeout.
                return (long) Math.ceil(value);
            }
        }
        return -1;
    }

    // The values of the `securityMechanism` driver property are the constants of the JCC `DB2BaseDataSource`.
    private static short getSecurityMechanismCode(String mechanism) {
        return switch (mechanism) {
            case "CLEAR_TEXT_PASSWORD" -> DB2BaseDataSource.CLEAR_TEXT_PASSWORD_SECURITY;
            case "ENCRYPTED_PASSWORD" -> DB2BaseDataSource.ENCRYPTED_PASSWORD_SECURITY;
            case "ENCRYPTED_USER_AND_PASSWORD" -> DB2BaseDataSource.ENCRYPTED_USER_AND_PASSWORD_SECURITY;
            case "KERBEROS" -> DB2BaseDataSource.KERBEROS_SECURITY;
            case "ENCRYPTED_USER_PASSWORD_AND_DATA" -> DB2BaseDataSource.ENCRYPTED_USER_PASSWORD_AND_DATA_SECURITY;
            case "TLS_CLIENT_CERTIFICATE" -> DB2BaseDataSource.TLS_CLIENT_CERTIFICATE_SECURITY;
            default -> throw new IllegalArgumentException("Unsupported security mechanism: " + mechanism);
        };
    }

    @SuppressWarnings("unchecked")
    private static void addSecureSocketOptions(BMap<BString, Object> secureSocket, BMap<BString, Object> properties) {
        if (secureSocket == null) {
            return;
        }
        properties.put(Constants.DriverProps.SSL_CONNECTION, true);

        BMap<BString, Object> trustStore =
                (BMap<BString, Object>) secureSocket.getMapValue(Constants.SecureSocket.CERT);
        if (trustStore != null) {
            BString path = trustStore.getStringValue(Constants.SecureSocket.STORE_PATH);
            properties.put(Constants.DriverProps.SSL_TRUSTSTORE_LOCATION, path);
            properties.put(Constants.DriverProps.SSL_TRUSTSTORE_PASSWORD,
                    trustStore.getStringValue(Constants.SecureSocket.STORE_PASSWORD));
            properties.put(Constants.DriverProps.SSL_TRUSTSTORE_TYPE, getStoreType(path.getValue()));
        }
        BString certFile = secureSocket.getStringValue(Constants.SecureSocket.CERT_FILE);
        if (certFile != null) {
            properties.put(Constants.DriverProps.SSL_CERT_LOCATION, certFile);
        }
        BMap<BString, Object> keyStore = (BMap<BString, Object>) secureSocket.getMapValue(Constants.SecureSocket.KEY);
        if (keyStore != null) {
            BString path = keyStore.getStringValue(Constants.SecureSocket.STORE_PATH);
            properties.put(Constants.DriverProps.SSL_KEYSTORE_LOCATION, path);
            properties.put(Constants.DriverProps.SSL_KEYSTORE_PASSWORD,
                    keyStore.getStringValue(Constants.SecureSocket.STORE_PASSWORD));
            properties.put(Constants.DriverProps.SSL_KEYSTORE_TYPE, getStoreType(path.getValue()));
        }
        BString tlsVersion = secureSocket.getStringValue(Constants.SecureSocket.TLS_VERSION);
        if (tlsVersion != null) {
            properties.put(Constants.DriverProps.SSL_VERSION, tlsVersion);
        }
        // The JCC driver validates the host name by default, so the value is always set explicitly.
        boolean verifyHostName = secureSocket.getBooleanValue(Constants.SecureSocket.VERIFY_HOST_NAME);
        properties.put(Constants.DriverProps.SSL_HOSTNAME_VALIDATION,
                StringUtils.fromString(verifyHostName ? "BASIC" : "OFF"));
    }

    /**
     * Finds the type of a key store or trust store from the first bytes of the file, so that the file name does not
     * matter. When the file cannot be read, the type is taken from the file extension and the driver reports the
     * unreadable file when it opens the connection.
     */
    static BString getStoreType(String path) {
        byte[] header = new byte[4];
        try (InputStream in = Files.newInputStream(Paths.get(path))) {
            if (in.readNBytes(header, 0, header.length) == header.length) {
                int magic = ByteBuffer.wrap(header).getInt();
                if (magic == JKS_MAGIC) {
                    return StringUtils.fromString("JKS");
                }
                if (magic == JCEKS_MAGIC) {
                    return StringUtils.fromString("JCEKS");
                }
                return StringUtils.fromString("PKCS12");
            }
        } catch (IOException | InvalidPathException | SecurityException e) {
            // Fall back to the file extension below.
        }
        return StringUtils.fromString(path.toLowerCase(Locale.ROOT).endsWith(".jks") ? "JKS" : "PKCS12");
    }
}
