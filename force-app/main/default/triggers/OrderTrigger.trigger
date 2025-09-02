// OrderTrigger.trigger
// -----------------------------------------------------
// One-trigger-per-object, délègue la logique aux handlers.
trigger OrderTrigger on Order (before update,after insert, after delete) {
    if (Trigger.isBefore && Trigger.isUpdate) {
        OrderValidationHandler.handleStatusValidation(Trigger.new, Trigger.oldMap);
    }
    if (Trigger.isAfter && Trigger.isInsert) {
        OrderInsertionHandler.handlePostInsert(Trigger.new);
    }
    if (Trigger.isAfter && Trigger.isDelete) {
        OrderDeletionHandler.handlePostDelete(Trigger.old);
    }
}
