import ballerina/file;
import ballerina/log;
import ballerina/uuid;
import ballerinax/rabbitmq;

@rabbitmq:ServiceConfig {
    queueName: PDF_GEN_QUEUE,
    config: {
        durable: true,
        arguments: generateDLXArgs(PDF_GEN_EXCHANGE, PDF_GEN_RETRY_ROUTING, false)
    }
}
service on new rabbitmq:Listener(rabbitmq:DEFAULT_HOST, rabbitmq:DEFAULT_PORT) {
    remote function onMessage(IntermediateMessage message) returns error? {
        InvoiceWithTax invoiceWithTax = message.content;
        string invoiceNumber = invoiceWithTax.invoiceNumber;
        log:printInfo(string `Invoice ${invoiceNumber}: Received for PDF generation`);

        // Step 2: Generate PDF invoice
        string tempDir = check file:createTempDir("invoice-");
        string filePath = tempDir + "/" + uuid:createRandomUuid() + ".pdf";
        error? e = generatePDF(invoiceWithTax, filePath);
        if e is error {
            log:printError(string `Invoice ${invoiceNumber}: Failed to generate PDF`, e);
            check retryOnFailure(message, invoiceNumber);
            return;
        }
        invoiceWithTax.pdfFilePath = filePath;
        log:printInfo(string `Invoice ${invoiceNumber}: Generated PDF at ${filePath}`);
        check rabbitmqClient->publishMessage({
            content: invoiceWithTax,
            routingKey: FILE_UPLOAD_ROUTING,
            exchange: FILE_UPLOAD_EXCHANGE
        });
    }
}
