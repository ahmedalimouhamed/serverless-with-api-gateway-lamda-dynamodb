exports.handler = async(event) => {
    const AWS = require('aws-sdk');
    const dynamodb = new AWS.DynamoDB.DocumentClient();
    const {v4: uuidv4} = require('uuid');

    try{
        const body = JSON.parse(event.body);
        const {name, email, age} = body;

        const user = {
            user_id: uuidv4(),
            name,
            email,
            age,
            created_at: new Date().toISOString()
        };

        const params = {
            TableName: process.env.USERS_TABLE,
            Item: user
        };

        await dynamodb.put(params).promise();

        return{
            statusCode: 201,
            headers: {
                'Content-Type': 'application/json',
                'Access-Control-Allow-Origin': '*'
            },
            body: JSON.stringify({
                message: 'User created successfully',
                user: user
            })
        }
    }catch(error){
        return {
            statusCode: 500,
            headers: {
                'Access-Control-Allow-Origin': '*'
            },
            body: JSON.stringify({error: error.message})
        };
    }
}