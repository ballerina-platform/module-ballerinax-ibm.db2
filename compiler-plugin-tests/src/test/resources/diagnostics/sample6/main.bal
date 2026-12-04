// Copyright (c) 2026, WSO2 LLC. (https://www.wso2.com).
//
// WSO2 LLC. licenses this file to you under the Apache License,
// Version 2.0 (the "License"); you may not use this file except
// in compliance with the License.
// You may obtain a copy of the License at
//
// http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing,
// software distributed under the License is distributed on an
// "AS IS" BASIS, WITHOUT WARRANTIES OR CONDITIONS OF ANY
// KIND, either express or implied.  See the License for the
// specific language governing permissions and limitations
// under the License.

import ballerinax/ibm.db2;

# sql:ConnectionPool parameter record with default optimized values
#
# + maxOpenConnections -   The maximum open connections
# + maxConnectionLifeTime - The maximum lifetime of a connection
# + minIdleConnections - The minimum idle time of a connection
type SqlConnectionPoolConfig record {|
    int maxOpenConnections = -10;
    decimal maxConnectionLifeTime = -180;
    int minIdleConnections = -5;
|};

# db2:Options parameter record with default optimized values
#
# + connectTimeout - Timeout to be used when establishing a connection
type Db2OptionsConfig record {|
    decimal connectTimeout = 10;
|};

# [Configurable] Allocation Db2 Database
#
# + hostname - database hostname
# + username - database username
# + password - database password
# + database - database name
# + port - database port
# + connectionPool - sql:ConnectionPool configurations, type: SqlConnectionPoolConfig
# + db2Options - db2:Options configurations, type: Db2OptionsConfig
type AllocationDatabase record {|
    string hostname;
    string username;
    string password;
    string database;
    int port = 50000;
    SqlConnectionPoolConfig connectionPool;
    Db2OptionsConfig db2Options;
|};

configurable AllocationDatabase allocationDatabase = ?;

final db2:Client allocationDbClient = check new (
    host = allocationDatabase.hostname,
    user = allocationDatabase.username,
    password = allocationDatabase.password,
    port = allocationDatabase.port,
    database = allocationDatabase.database,
    connectionPool = {
        ...allocationDatabase.connectionPool
    }
);
