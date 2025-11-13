import ballerina/log;
import ballerinax/rabbitmq;
import ballerina/http;
import ballerina/mime;

@rabbitmq:ServiceConfig {
    queueName: FILE_UPLOAD_QUEUE,
    config: {
        durable: true, 
        arguments: generateDLXArgs(FILE_UPLOAD_EXCHANGE, FILE_UPLOAD_RETRY_ROUTING, false)
    }
}
service on new rabbitmq:Listener(rabbitmq:DEFAULT_HOST, rabbitmq:DEFAULT_PORT) {
    remote function onMessage(IntermediateMessage message) returns error? {
        InvoiceWithTax invoiceWithTax = message.content;
        string invoiceNumber = invoiceWithTax.invoiceNumber;
        log:printInfo(string `Invoice ${invoiceNumber}: Received for file upload`);

        // Step 3: Upload PDF invoice to the file service
        if invoiceWithTax.pdfFilePath is () {
            log:printError(string `Invoice ${invoiceNumber}: PDF file path is not set`);
            check retryOnFailure(message, invoiceNumber); // TODO: send to the pdf gen service
            return;
        }
        error? e = uploadPDFToFileService(<string>invoiceWithTax.pdfFilePath);
        if e is error {
            log:printError(string `Invoice ${invoiceNumber}: Failed to upload PDF`, e);
            check retryOnFailure(message, invoiceNumber);
            return;
        }
        log:printInfo(string `Invoice ${invoiceNumber}: Uploaded PDF to the file service`);
        check rabbitmqClient->publishMessage({
            content: invoiceWithTax,
            routingKey: TAX_UPLOAD_ROUTING,
            exchange: TAX_UPLOAD_EXCHANGE
        });
    }
}

function uploadPDFToFileService(string filePath) returns error? {
    http:Request fileRequest = new;
    fileRequest.setFileAsPayload(filePath, contentType = mime:APPLICATION_PDF);
    string _ = check fileClient->/receive.post(fileRequest); 
}
