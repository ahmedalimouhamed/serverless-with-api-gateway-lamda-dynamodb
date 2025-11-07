exports.handler = async (event) => {
    const AWS = require('aws-sdk');
    const dynamodb = new AWS.DynamoDB.DocumentClient();
    
    try {
        // Récupérer l'ID utilisateur depuis les path parameters
        const userId = event.pathParameters?.id;
        
        if (!userId) {
            return {
                statusCode: 400,
                headers: {
                    'Content-Type': 'application/json',
                    'Access-Control-Allow-Origin': '*'
                },
                body: JSON.stringify({ error: 'User ID is required in the URL path' })
            };
        }

        const params = {
            TableName: process.env.USERS_TABLE,
            Key: {
                user_id: userId
            },
            ConditionExpression: 'attribute_exists(user_id)', // Vérifier que l'utilisateur existe
            ReturnValues: 'ALL_OLD'
        };

        const result = await dynamodb.delete(params).promise();

        return {
            statusCode: 200,
            headers: {
                'Content-Type': 'application/json',
                'Access-Control-Allow-Origin': '*'
            },
            body: JSON.stringify({
                message: 'User deleted successfully',
                deleted_user: result.Attributes
            })
        };
    } catch (error) {
        console.error('Error deleting user:', error);
        
        if (error.code === 'ConditionalCheckFailedException') {
            return {
                statusCode: 404,
                headers: {
                    'Content-Type': 'application/json',
                    'Access-Control-Allow-Origin': '*'
                },
                body: JSON.stringify({ error: 'User not found' })
            };
        }
        
        return {
            statusCode: 500,
            headers: {
                'Content-Type': 'application/json',
                'Access-Control-Allow-Origin': '*'
            },
            body: JSON.stringify({ 
                error: 'Internal server error',
                details: error.message 
            })
        };
    }
};