import ballerina/log;
import ballerinax/rabbitmq;

@rabbitmq:ServiceConfig {
    queueName: TAX_UPLOAD_QUEUE,
    config: {
        durable: true,
        arguments: generateDLXArgs(TAX_UPLOAD_EXCHANGE, TAX_UPLOAD_RETRY_ROUTING, false)
    }
}
service on new rabbitmq:Listener(rabbitmq:DEFAULT_HOST, rabbitmq:DEFAULT_PORT) {
    remote function onMessage(IntermediateMessage message) returns error? {
         InvoiceWithTax invoiceWithTax = message.content;
        string invoiceNumber = invoiceWithTax.invoiceNumber;
        log:printInfo(string `Invoice ${invoiceNumber}: Received for tax upload`);

        // Step 4: Upload total tax amount to the tax service
        error? e = uploadTotalTaxAmount(invoiceWithTax);
        if e is error {
            log:printError(string `Invoice ${invoiceNumber}: Failed to upload total tax amount`, e);
            check retryOnFailure(message, invoiceNumber);
            return;
        }
        log:printInfo(string `Invoice ${invoiceNumber}: Uploaded total tax amount successfully`);
    }
}

function uploadTotalTaxAmount(InvoiceWithTax invoiceWithTax) returns error? {
    TaxSubmission taxSubmission = {
        invoice_id: invoiceWithTax.invoiceNumber,
        date: invoiceWithTax.date,
        total_tax: invoiceWithTax.lineItems.reduce(
            function (float total, LineItemWithTax item) returns float {
                return total + item.tax;
            }, 0.0)
    };
    return taxClient->/submit\-total\-tax.post(taxSubmission);
}
