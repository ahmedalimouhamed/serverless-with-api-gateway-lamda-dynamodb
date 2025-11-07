#Fournisseur AWS
terraform{
    required_providers {
      aws = {
        source = "hashicorp/aws"
        version = "~> 5.0"
      }
    }
}

provider "aws"{
    region = "us-east-1"
}

#Table DynamoDB
resource "aws_dynamodb_table" "users" {
  name = "users-table"
  billing_mode = "PAY_PER_REQUEST"
  hash_key = "user_id"

  attribute {
    name = "user_id"
    type = "S"
  }

  attribute{
    name = "email"
    type = "S"
  }

  global_secondary_index{
    name = "email-index"
    hash_key = "email"
    projection_type = "ALL"
    read_capacity = 5
    write_capacity = 5
  }

  tags = {
    Name = "users-table"
    Envirnment = "dev"
  }
}

resource "aws_iam_role" "lambda_role" {
  name = "lambda-execution-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
        {
            Action = "sts:AssumeRole"
            Effect = "Allow"
            Principal = {
                Service = "lambda.amazonaws.com"
            }
        }
    ]
  })
}

#Politique IAM pour lambda
resource "aws_iam_role_policy" "lambda_policy" {
  name = "lambda-dynamodb-policy"
  role = aws_iam_role.lambda_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
        {
            Effect = "Allow"
            Action = [
                "logs:CreateLogGroup",
                "logs:CreateLogStream",
                "logs:PutLogEvents"
            ]
            Resource = "arn:aws:logs:*:*:*"
        },

        {
            Effect = "Allow"
            Action = [
                "dynamodb:GetItem",
                "dynamodb:PutItem",
                "dynamodb:UpdateItem",
                "dynamodb:DeleteItem",
                "dynamodb:Scan",
                "dynamodb:Query"
            ]
            Resource = aws_dynamodb_table.users.arn
        }
    ]
  })
}

#Fonction lambda - GET users
resource "aws_lambda_function" "get_users" {
  filename = "lambda-get-users.zip"
  function_name = "get-users"
  role = aws_iam_role.lambda_role.arn
  handler = "index.handler"
  runtime = "nodejs18.x"
  timeout = 30

  environment {
    variables = {
        USERS_TABLE = aws_dynamodb_table.users.name
    }
  }

  tags = {
    Name = "get-users-lambda"
  }
}

#Fonction Lambda - Post user
resource "aws_lambda_function" "post_user"{
    filename = "lambda-post-user.zip"
    function_name = "post-user"
    role = aws_iam_role.lambda_role.arn
    handler = "index.handler"
    runtime = "nodejs18.x"
    timeout = 30

    environment {
      variables = {
        USERS_TABLE = aws_dynamodb_table.users.name
      }
    }

    tags = {
        Name = "post-user-lambda"
    }
}

#Fonction Lambda Put User
resource "aws_lambda_function" "put_user" {
  filename = "lambda-put-user.zip"
  function_name = "put-user"
  role = aws_iam_role.lambda_role.arn
  handler = "index.handler"
  runtime = "nodejs18.x"
  timeout = 30

  environment {
    variables = {
      USERS_TABLE = aws_dynamodb_table.users.name
    }
  }

  tags = {
    Name = "put-user-lambda"
  }
}

#Fonction Lambda - Delete User
resource "aws_lambda_function" "delete_user"{
    filename = "lambda-delete-user.zip"
    function_name = "delete-user"
    role = aws_iam_role.lambda_role.arn
    handler = "index.handler"
    runtime = "nodejs18.x"
    timeout = 30

    environment {
      variables = {
        USERS_TABLE = aws_dynamodb_table.users.name
      }
    }

    tags = {
        Name = "delete-user-lambda"
    }
}

#API Gateway
resource "aws_apigatewayv2_api" "main" {
  name = "serverless-api"
  protocol_type = "HTTP"
  description = "Serverless API with Lambda and DynamoDB"

  cors_configuration{
    allow_origins = ["*"]
    allow_methods = ["GET", "POST", "PUT", "DELETE", "OPTIONS"]
    allow_headers = ["*"]
  }
}

#Stage API Gateway
resource "aws_apigatewayv2_stage" "dev" {
  api_id = aws_apigatewayv2_api.main.id
  name = "dev"
  auto_deploy = true
}

#Integrations Lambda avec API Gateway
resource "aws_apigatewayv2_integration" "get_users" {
  api_id = aws_apigatewayv2_api.main.id
  integration_type = "AWS_PROXY"
  integration_method = "POST"
  integration_uri = aws_lambda_function.get_users.invoke_arn
}

resource "aws_apigatewayv2_integration" "post_user" {
  api_id = aws_apigatewayv2_api.main.id
  integration_type = "AWS_PROXY"
  integration_method = "POST"
  integration_uri = aws_lambda_function.post_user.invoke_arn
}

resource "aws_apigatewayv2_integration" "put_user" {
  api_id = aws_apigatewayv2_api.main.id
  integration_type = "AWS_PROXY"
  integration_method = "POST"
  integration_uri = aws_lambda_function.put_user.invoke_arn
}

resource "aws_apigatewayv2_integration" "delete_user" {
  api_id = aws_apigatewayv2_api.main.id
  integration_type = "AWS_PROXY"
  integration_method = "POST"
  integration_uri = aws_lambda_function.delete_user.invoke_arn
}

#Route API Gateway
resource "aws_apigatewayv2_route" "get_users" {
  api_id = aws_apigatewayv2_api.main.id
  route_key = "GET /users"
  target = "integrations/${aws_apigatewayv2_integration.get_users.id}"
}

resource "aws_apigatewayv2_route" "post_user" {
  api_id = aws_apigatewayv2_api.main.id
  route_key = "POST /users"
  target = "integrations/${aws_apigatewayv2_integration.post_user.id}"
}

resource "aws_apigatewayv2_route" "put_user" {
  api_id = aws_apigatewayv2_api.main.id
  route_key = "PUT /users/{id}"
  target = "integrations/${aws_apigatewayv2_integration.put_user.id}"
}

resource "aws_apigatewayv2_route" "delete_user" {
  api_id = aws_apigatewayv2_api.main.id
  route_key = "DELETE /users/{id}"
  target = "integrations/${aws_apigatewayv2_integration.delete_user.id}"
}

#Permission Lambda
resource "aws_lambda_permission" "api_gw_get"{
  statement_id = "AllowExecutionFromAPIGateway"
  action = "lambda:InvokeFunction"
  function_name = aws_lambda_function.get_users.function_name
  principal = "apigateway.amazonaws.com"
  source_arn = "${aws_apigatewayv2_api.main.execution_arn}/*/*"
}

resource "aws_lambda_permission" "api_gw_post" {
  statement_id = "AllowExecutionFromAPIGateway"
  action = "lambda:InvokeFunction"
  function_name = aws_lambda_function.post_user.function_name
  principal = "apigateway.amazonaws.com"
  source_arn = "${aws_apigatewayv2_api.main.execution_arn}/*/*"
}

resource "aws_lambda_permission" "api_gw_put" {
  statement_id = "AllowExecutionFromAPIGateway"
  action = "lambda:InvokeFunction"
  function_name = aws_lambda_function.put_user.function_name
  principal = "apigateway.amazonaws.com"
  source_arn = "${aws_apigatewayv2_api.main.execution_arn}/*/*"
}

resource "aws_lambda_permission" "api_gw_delete" {
  statement_id = "AllowExecutionFromAPIGateway"
  action = "lambda:InvokeFunction"
  function_name = aws_lambda_function.delete_user.function_name
  principal = "apigateway.amazonaws.com"
  source_arn = "${aws_apigatewayv2_api.main.execution_arn}/*/*"
}

#Code Lambda exemple (GET users)
data "archive_file" "get_users_lambda"{
    type = "zip"
    output_path = "lambda-get-users.zip"

    source {
        content = <<EOF
            exports.handler = async (event) => {
                const AWS = require('aws-sdk');
                const dynamodb = new AWS.DynamoDB.DocumentClient();

                try{
                    const params = {
                        TableName: process.env.USERS_TABLE
                    };

                    const result = await dynamodb.scan(params).promise();

                    return {
                        statusCode: 200,
                        headers: {
                            'Content-Type': 'application/json',
                            'Access-Control-Allow-Origin': '*'
                        },
                        body: JSON.stringify({
                            users: result.Items,
                            count: result.Count
                        })
                    };
                }catch(error){
                    return {
                        statusCode: 500,
                        body: JSON.stringify({error: error.message})
                    }
                }
            }
        EOF
        filename = "index.js"
    }
}

#Outputs
output "api_url"{
    description = "URL de l'API Gateway"
    value = "${aws_apigatewayv2_api.main.api_endpoint}/dev"
}

output "dynamodb_table" {
  description = "Nom de la table DynamoDB"
  value = aws_dynamodb_table.users.name
}

output "lambda_functions"{
    description = "Noms des fonctions Lambda"
    value = {
        get_users = aws_lambda_function.get_users.function_name
        post_user = aws_lambda_function.post_user.function_name
        put_user = aws_lambda_function.put_user.function_name
        delete_user = aws_lambda_function.delete_user.function_name
    }
}