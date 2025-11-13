import ballerinax/rabbitmq;
import ballerina/http;

const TAX_CALC_EXCHANGE = "tax_calculation.exchange";
const PDF_GEN_EXCHANGE = "pdf_generation.exchange";
const FILE_UPLOAD_EXCHANGE = "file_upload.exchange";
const TAX_UPLOAD_EXCHANGE = "tax_upload.exchange";

const TAX_CALC_ROUTING = "tax_calculation.routing";
const PDF_GEN_ROUTING = "pdf_generation.routing";
const FILE_UPLOAD_ROUTING = "file_upload.routing";
const TAX_UPLOAD_ROUTING = "tax_upload.routing";

const TAX_CALC_RETRY_ROUTING = "tax_calculation.retry.routing";
const PDF_GEN_RETRY_ROUTING = "pdf_generation.retry.routing";
const FILE_UPLOAD_RETRY_ROUTING = "file_upload.retry.routing";
const TAX_UPLOAD_RETRY_ROUTING = "tax_upload.retry.routing";

const TAX_CALC_QUEUE = "tax_calculation.queue";
const PDF_GEN_QUEUE = "pdf_generation.queue";
const FILE_UPLOAD_QUEUE = "file_upload.queue";
const TAX_UPLOAD_QUEUE = "tax_upload.queue";

const TAX_CALC_RETRY_QUEUE = "tax_calculation.retry.queue";
const PDF_GEN_RETRY_QUEUE = "pdf_generation.retry.queue";
const FILE_UPLOAD_RETRY_QUEUE = "file_upload.retry.queue";
const TAX_UPLOAD_RETRY_QUEUE = "tax_upload.retry.queue";

const DEAD_LETTER_QUEUE = "shared.dlq.queue";
const DEAD_LETTER_EXCHANGE = "shared.dlq.exchange";
const DEAD_LETTER_ROUTING = "shared.dlq.routing";

const MAX_RETRY_COUNT = 3;

final http:Client taxClient = check new("localhost:9091/tax-service/v1"
    // , { // TODO: generate the client for this
    // retryConfig: {
    //     count: 3,
    //     interval: 1.0,
    //     backOffFactor: 2.0,
    //     maxWaitInterval: 10.0,
    //     statusCodes: [408, 429, 500, 502, 503, 504]
    // }}
    );

final http:Client fileClient = check new("localhost:9092/file-service/v1"
    // , { // TODO: generate the client for this
    // retryConfig: {
    //     count: 3,
    //     interval: 1.0,
    //     backOffFactor: 2.0,
    //     maxWaitInterval: 10.0,
    //     statusCodes: [408, 429, 500, 502, 503, 504]
    //     }}
    );

final rabbitmq:Client rabbitmqClient = check new (rabbitmq:DEFAULT_HOST, rabbitmq:DEFAULT_PORT);

function init() returns error? {
    // Declare DLX, DLQ
    check rabbitmqClient->exchangeDeclare(DEAD_LETTER_EXCHANGE, rabbitmq:DIRECT_EXCHANGE, {durable: true});
    check rabbitmqClient->queueDeclare(DEAD_LETTER_QUEUE, {durable: true});
    check rabbitmqClient->queueBind(DEAD_LETTER_QUEUE, DEAD_LETTER_EXCHANGE, DEAD_LETTER_ROUTING);

    // Declare exchanges
    check rabbitmqClient->exchangeDeclare(TAX_CALC_EXCHANGE, rabbitmq:DIRECT_EXCHANGE, {durable: true});
    check rabbitmqClient->queueDeclare(TAX_CALC_QUEUE, {durable: true, arguments: generateDLXArgs(TAX_CALC_EXCHANGE, TAX_CALC_RETRY_ROUTING, false)});
    check rabbitmqClient->queueBind(TAX_CALC_QUEUE, TAX_CALC_EXCHANGE, TAX_CALC_ROUTING);
    check rabbitmqClient->queueDeclare(TAX_CALC_RETRY_QUEUE, {durable: true, arguments: generateDLXArgs(TAX_CALC_EXCHANGE, TAX_CALC_ROUTING, true)});
    check rabbitmqClient->queueBind(TAX_CALC_RETRY_QUEUE, TAX_CALC_EXCHANGE, TAX_CALC_RETRY_ROUTING);

    check rabbitmqClient->exchangeDeclare(PDF_GEN_EXCHANGE, rabbitmq:DIRECT_EXCHANGE, {durable: true});
    check rabbitmqClient->queueDeclare(PDF_GEN_QUEUE, {durable: true, arguments: generateDLXArgs(PDF_GEN_EXCHANGE, PDF_GEN_RETRY_ROUTING, false)});
    check rabbitmqClient->queueBind(PDF_GEN_QUEUE, PDF_GEN_EXCHANGE, PDF_GEN_ROUTING);
    check rabbitmqClient->queueDeclare(PDF_GEN_RETRY_QUEUE, {durable: true, arguments: generateDLXArgs(PDF_GEN_EXCHANGE, PDF_GEN_ROUTING, true)});
    check rabbitmqClient->queueBind(PDF_GEN_RETRY_QUEUE, PDF_GEN_EXCHANGE, PDF_GEN_RETRY_ROUTING);

    check rabbitmqClient->exchangeDeclare(FILE_UPLOAD_EXCHANGE, rabbitmq:DIRECT_EXCHANGE, {durable: true});
    check rabbitmqClient->queueDeclare(FILE_UPLOAD_QUEUE, {durable: true, arguments: generateDLXArgs(FILE_UPLOAD_EXCHANGE, FILE_UPLOAD_RETRY_ROUTING, false)});
    check rabbitmqClient->queueBind(FILE_UPLOAD_QUEUE, FILE_UPLOAD_EXCHANGE, FILE_UPLOAD_ROUTING);
    check rabbitmqClient->queueDeclare(FILE_UPLOAD_RETRY_QUEUE, {durable: true, arguments: generateDLXArgs(FILE_UPLOAD_EXCHANGE, FILE_UPLOAD_ROUTING, true)});
    check rabbitmqClient->queueBind(FILE_UPLOAD_RETRY_QUEUE, FILE_UPLOAD_EXCHANGE, FILE_UPLOAD_RETRY_ROUTING);

    check rabbitmqClient->exchangeDeclare(TAX_UPLOAD_EXCHANGE, rabbitmq:DIRECT_EXCHANGE, {durable: true});
    check rabbitmqClient->queueDeclare(TAX_UPLOAD_QUEUE, {durable: true, arguments: generateDLXArgs(TAX_UPLOAD_EXCHANGE, TAX_UPLOAD_RETRY_ROUTING, false)});
    check rabbitmqClient->queueBind(TAX_UPLOAD_QUEUE, TAX_UPLOAD_EXCHANGE, TAX_UPLOAD_ROUTING);
    check rabbitmqClient->queueDeclare(TAX_UPLOAD_RETRY_QUEUE, {durable: true, arguments: generateDLXArgs(TAX_UPLOAD_EXCHANGE, TAX_UPLOAD_ROUTING, true)});
    check rabbitmqClient->queueBind(TAX_UPLOAD_RETRY_QUEUE, TAX_UPLOAD_EXCHANGE, TAX_UPLOAD_RETRY_ROUTING);
}

function generateDLXArgs(string dlx, string routingKey, boolean isTtl) returns map<anydata> {
    map<anydata> args = {
        "x-dead-letter-exchange": dlx,
        "x-dead-letter-routing-key": routingKey
    };
    if isTtl {
        args["x-message-ttl"] = 60000;
    }
    return args;
}
