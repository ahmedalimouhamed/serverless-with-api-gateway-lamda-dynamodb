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

        const body = JSON.parse(event.body || '{}');
        const { name, email, age } = body;

        // Vérifier qu'au moins un champ à mettre à jour est fourni
        if (!name && !email && age === undefined) {
            return {
                statusCode: 400,
                headers: {
                    'Content-Type': 'application/json',
                    'Access-Control-Allow-Origin': '*'
                },
                body: JSON.stringify({ error: 'At least one field (name, email, or age) must be provided for update' })
            };
        }

        // Construire l'expression de mise à jour dynamiquement
        let updateExpression = 'SET ';
        const expressionAttributeNames = {};
        const expressionAttributeValues = {};
        
        if (name) {
            updateExpression += '#name = :name, ';
            expressionAttributeNames['#name'] = 'name';
            expressionAttributeValues[':name'] = name;
        }
        
        if (email) {
            updateExpression += '#email = :email, ';
            expressionAttributeNames['#email'] = 'email';
            expressionAttributeValues[':email'] = email;
        }
        
        if (age !== undefined) {
            updateExpression += '#age = :age, ';
            expressionAttributeNames['#age'] = 'age';
            expressionAttributeValues[':age'] = age;
        }
        
        // Ajouter le timestamp de mise à jour
        updateExpression += '#updated_at = :updated_at';
        expressionAttributeNames['#updated_at'] = 'updated_at';
        expressionAttributeValues[':updated_at'] = new Date().toISOString();

        const params = {
            TableName: process.env.USERS_TABLE,
            Key: {
                user_id: userId
            },
            UpdateExpression: updateExpression,
            ExpressionAttributeNames: expressionAttributeNames,
            ExpressionAttributeValues: expressionAttributeValues,
            ConditionExpression: 'attribute_exists(user_id)', // Vérifier que l'utilisateur existe
            ReturnValues: 'ALL_NEW'
        };

        const result = await dynamodb.update(params).promise();

        return {
            statusCode: 200,
            headers: {
                'Content-Type': 'application/json',
                'Access-Control-Allow-Origin': '*'
            },
            body: JSON.stringify({
                message: 'User updated successfully',
                user: result.Attributes
            })
        };
    } catch (error) {
        console.error('Error updating user:', error);
        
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