import ballerina/log;
import ballerinax/rabbitmq;

function retryOnFailure(rabbitmq:AnydataMessage message, string invoiceNumber) returns error? {
    map<anydata>? headers = message.properties?.headers;
    int retryCount = 1;
    if headers is () || headers["x-retry-count"] is () {
        retryCount = 1;
    } else {
        retryCount = <int>headers["x-retry-count"] + 1;
    }
    if retryCount > MAX_RETRY_COUNT {
        log:printError(string `Invoice ${invoiceNumber}: Max retry count exceeded. Sending to dead letter queue.`);
        check rabbitmqClient->publishMessage({
            content: message.content,
            routingKey: DEAD_LETTER_ROUTING,
            exchange: DEAD_LETTER_EXCHANGE
        });
        return;
    }
    check rabbitmqClient->publishMessage({
        content: message.content,
        routingKey: PDF_GEN_RETRY_ROUTING,
        exchange: PDF_GEN_EXCHANGE,
        properties: {headers: {"x-retry-count": retryCount.toBalString()}}
    });
}
