package com.shagun.security;

import com.shagun.common.ApiException;
import com.shagun.auth.PhoneIdentityLock;
import com.shagun.user.User;
import com.shagun.user.UserRepository;
import org.aspectj.lang.ProceedingJoinPoint;
import org.aspectj.lang.annotation.Around;
import org.aspectj.lang.annotation.Aspect;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Component;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.TransactionStatus;
import org.springframework.transaction.support.DefaultTransactionDefinition;
import org.springframework.dao.CannotAcquireLockException;

/** Serializes authenticated writes for one account with account deletion, across app instances. */
@Aspect
@Component
public class AuthenticatedMutationGuard {
    private final UserRepository users;
    private final PlatformTransactionManager transactions;
    private final PhoneIdentityLock phoneLocks;

    public AuthenticatedMutationGuard(UserRepository users, PlatformTransactionManager transactions, PhoneIdentityLock phoneLocks) {
        this.users = users;
        this.transactions = transactions;
        this.phoneLocks = phoneLocks;
    }

    @Around("(@annotation(org.springframework.web.bind.annotation.PostMapping) || " +
            "@annotation(org.springframework.web.bind.annotation.PutMapping) || " +
            "@annotation(org.springframework.web.bind.annotation.PatchMapping) || " +
            "@annotation(org.springframework.web.bind.annotation.DeleteMapping)) && " +
            "!within(com.shagun.auth.AuthController)")
    public Object lockAccount(ProceedingJoinPoint call) throws Throwable {
        Authentication authentication = SecurityContextHolder.getContext().getAuthentication();
        if (authentication == null || !(authentication.getPrincipal() instanceof UserPrincipal principal))
            return call.proceed();
        for (int attempt = 0; ; attempt++) {
            TransactionStatus tx = transactions.getTransaction(new DefaultTransactionDefinition());
            try {
                boolean deleting = call.getSignature().getDeclaringTypeName().equals("com.shagun.user.UserController") && call.getSignature().getName().equals("delete");
                if (deleting) phoneLocks.acquire(principal.mobile());
                User user = users.findByIdForUpdate(principal.id()).orElseThrow(() -> ApiException.unauthorized("Account not found"));
                if (user.isDeleted() || user.getTokenVersion() != principal.tokenVersion())
                    throw ApiException.unauthorized("Session expired. Please log in again.");
                Object result = call.proceed();
                if (deleting) phoneLocks.release(principal.mobile());
                transactions.commit(tx);
                return result;
            } catch (Throwable error) {
                if (!tx.isCompleted()) transactions.rollback(tx);
                if (attempt >= 3 || !isDeadlock(error)) throw error;
                try { Thread.sleep(20L * (attempt + 1)); }
                catch (InterruptedException interrupted) {
                    Thread.currentThread().interrupt();
                    throw interrupted;
                }
            }
        }
    }

    private static boolean isDeadlock(Throwable error) {
        for (Throwable current = error; current != null; current = current.getCause()) {
            if (current instanceof CannotAcquireLockException) return true;
            if (current instanceof java.sql.SQLException sql && "40001".equals(sql.getSQLState())) return true;
        }
        return false;
    }
}
