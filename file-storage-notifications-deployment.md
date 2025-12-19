# File Storage, Notifications & Deployment Strategy

## Part 1: File Storage and Attachment Handling

### Overview

This section outlines the strategy for handling file uploads, storage, and retrieval for card attachments in the kanban board application.

### Storage Solution: MinIO (S3-Compatible)

**Why MinIO:**
- S3-compatible API (easy migration to AWS S3 if needed)
- Self-hosted on OpenShift
- High performance and scalability
- Built-in redundancy and data protection
- Cost-effective for on-premises deployment

### Architecture

```mermaid
graph LR
    A[Client] -->|Upload Request| B[Quarkus API]
    B -->|Generate Presigned URL| C[MinIO]
    A -->|Direct Upload| C
    C -->|Store File| D[Object Storage]
    B -->|Save Metadata| E[(PostgreSQL)]
    A -->|Download Request| B
    B -->|Generate Presigned URL| C
    C -->|Serve File| A
```

### File Upload Flow

#### 1. Request Upload URL

```http
POST /api/v1/cards/{cardId}/attachments/upload-url
Content-Type: application/json

{
  "filename": "document.pdf",
  "contentType": "application/pdf",
  "fileSize": 1024000
}
```

**Response:**
```json
{
  "success": true,
  "data": {
    "uploadUrl": "https://minio.example.com/bucket/uuid/document.pdf?signature=...",
    "attachmentId": "uuid",
    "expiresIn": 300
  }
}
```

#### 2. Upload File Directly to MinIO

```javascript
// Client-side upload
const uploadFile = async (file: File, cardId: string) => {
  // Get presigned URL
  const { uploadUrl, attachmentId } = await api.getUploadUrl(cardId, {
    filename: file.name,
    contentType: file.type,
    fileSize: file.size
  });
  
  // Upload directly to MinIO
  await fetch(uploadUrl, {
    method: 'PUT',
    body: file,
    headers: {
      'Content-Type': file.type
    }
  });
  
  // Confirm upload
  await api.confirmUpload(attachmentId);
  
  return attachmentId;
};
```

#### 3. Confirm Upload

```http
POST /api/v1/attachments/{attachmentId}/confirm
```

### File Download Flow

```http
GET /api/v1/attachments/{attachmentId}/download
```

**Response:**
```json
{
  "success": true,
  "data": {
    "downloadUrl": "https://minio.example.com/bucket/uuid/document.pdf?signature=...",
    "filename": "document.pdf",
    "expiresIn": 300
  }
}
```

### Implementation

#### Quarkus Service

```java
@ApplicationScoped
public class FileStorageService {
    
    @Inject
    MinioClient minioClient;
    
    @ConfigProperty(name = "minio.bucket.name")
    String bucketName;
    
    @ConfigProperty(name = "minio.url.expiry")
    int urlExpiry; // seconds
    
    public UploadUrlResponse generateUploadUrl(
        UUID cardId,
        String filename,
        String contentType,
        long fileSize
    ) throws Exception {
        // Validate file
        validateFile(filename, contentType, fileSize);
        
        // Generate unique object key
        String objectKey = generateObjectKey(cardId, filename);
        
        // Generate presigned URL
        String uploadUrl = minioClient.getPresignedObjectUrl(
            GetPresignedObjectUrlArgs.builder()
                .method(Method.PUT)
                .bucket(bucketName)
                .object(objectKey)
                .expiry(urlExpiry)
                .build()
        );
        
        // Create attachment record
        Attachment attachment = new Attachment();
        attachment.setCardId(cardId);
        attachment.setFilename(filename);
        attachment.setFilePath(objectKey);
        attachment.setMimeType(contentType);
        attachment.setFileSize(fileSize);
        attachment.setUserId(getCurrentUserId());
        attachment.setStatus(AttachmentStatus.PENDING);
        
        attachmentRepository.persist(attachment);
        
        return new UploadUrlResponse(uploadUrl, attachment.getId(), urlExpiry);
    }
    
    public void confirmUpload(UUID attachmentId) throws Exception {
        Attachment attachment = attachmentRepository.findById(attachmentId);
        
        if (attachment == null) {
            throw new NotFoundException("Attachment not found");
        }
        
        // Verify file exists in MinIO
        boolean exists = minioClient.statObject(
            StatObjectArgs.builder()
                .bucket(bucketName)
                .object(attachment.getFilePath())
                .build()
        ) != null;
        
        if (!exists) {
            throw new BadRequestException("File not uploaded");
        }
        
        // Update status
        attachment.setStatus(AttachmentStatus.COMPLETED);
        attachmentRepository.persist(attachment);
        
        // Broadcast attachment added event
        websocketService.broadcastAttachmentAdded(attachment);
    }
    
    public DownloadUrlResponse generateDownloadUrl(UUID attachmentId) throws Exception {
        Attachment attachment = attachmentRepository.findById(attachmentId);
        
        if (attachment == null) {
            throw new NotFoundException("Attachment not found");
        }
        
        // Check permissions
        if (!hasAccessToCard(getCurrentUserId(), attachment.getCardId())) {
            throw new ForbiddenException("Access denied");
        }
        
        // Generate presigned URL
        String downloadUrl = minioClient.getPresignedObjectUrl(
            GetPresignedObjectUrlArgs.builder()
                .method(Method.GET)
                .bucket(bucketName)
                .object(attachment.getFilePath())
                .expiry(urlExpiry)
                .build()
        );
        
        return new DownloadUrlResponse(
            downloadUrl,
            attachment.getFilename(),
            urlExpiry
        );
    }
    
    private void validateFile(String filename, String contentType, long fileSize) {
        // Check file size (max 50MB)
        if (fileSize > 50 * 1024 * 1024) {
            throw new BadRequestException("File size exceeds 50MB limit");
        }
        
        // Check file type
        List<String> allowedTypes = Arrays.asList(
            "image/jpeg", "image/png", "image/gif",
            "application/pdf",
            "application/msword",
            "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
            "application/vnd.ms-excel",
            "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
            "text/plain"
        );
        
        if (!allowedTypes.contains(contentType)) {
            throw new BadRequestException("File type not allowed");
        }
    }
    
    private String generateObjectKey(UUID cardId, String filename) {
        String sanitizedFilename = sanitizeFilename(filename);
        String uuid = UUID.randomUUID().toString();
        return String.format("cards/%s/%s-%s", cardId, uuid, sanitizedFilename);
    }
}
```

### File Security

#### Virus Scanning

```java
@ApplicationScoped
public class VirusScanService {
    
    @Inject
    ClamAVClient clamAV;
    
    public void scanFile(String objectKey) throws Exception {
        // Download file from MinIO
        InputStream fileStream = minioClient.getObject(
            GetObjectArgs.builder()
                .bucket(bucketName)
                .object(objectKey)
                .build()
        );
        
        // Scan with ClamAV
        ScanResult result = clamAV.scan(fileStream);
        
        if (result.isInfected()) {
            // Delete infected file
            minioClient.removeObject(
                RemoveObjectArgs.builder()
                    .bucket(bucketName)
                    .object(objectKey)
                    .build()
            );
            
            throw new SecurityException("File contains malware");
        }
    }
}
```

#### Access Control

- Presigned URLs expire after 5 minutes
- User must have access to the card to download attachments
- All uploads are scanned for viruses
- File metadata stored in database with user tracking

### Storage Quotas

```java
@ApplicationScoped
public class StorageQuotaService {
    
    public void checkQuota(UUID organizationId, long fileSize) {
        long currentUsage = attachmentRepository.getTotalSize(organizationId);
        long quota = getOrganizationQuota(organizationId);
        
        if (currentUsage + fileSize > quota) {
            throw new QuotaExceededException("Storage quota exceeded");
        }
    }
    
    public StorageUsage getUsage(UUID organizationId) {
        long totalSize = attachmentRepository.getTotalSize(organizationId);
        long fileCount = attachmentRepository.getFileCount(organizationId);
        long quota = getOrganizationQuota(organizationId);
        
        return new StorageUsage(totalSize, fileCount, quota);
    }
}
```

---

## Part 2: Notification System Architecture

### Overview

The notification system provides real-time and asynchronous notifications to users about relevant events in the kanban board application.

### Notification Channels

1. **In-App Notifications**: Real-time notifications in the application
2. **Email Notifications**: Asynchronous email delivery
3. **Browser Push Notifications**: (Future) Web push notifications

### Architecture

```mermaid
graph TB
    A[Event Source] -->|Trigger| B[Notification Service]
    B -->|Create| C[(Notification DB)]
    B -->|Publish| D[Redis Queue]
    D -->|Consume| E[Notification Worker]
    E -->|WebSocket| F[In-App]
    E -->|SMTP| G[Email]
    E -->|Push API| H[Browser Push]
```

### Notification Types

```java
public enum NotificationType {
    CARD_ASSIGNED("card_assigned", "Card assigned to you"),
    CARD_MENTIONED("card_mentioned", "You were mentioned"),
    CARD_MOVED("card_moved", "Card moved to {column}"),
    CARD_DUE_SOON("card_due_soon", "Card due soon"),
    COMMENT_ADDED("comment_added", "New comment on card"),
    COMMENT_MENTIONED("comment_mentioned", "You were mentioned in a comment"),
    BOARD_INVITED("board_invited", "You were added to a board"),
    CARD_UPDATED("card_updated", "Card was updated");
    
    private final String code;
    private final String template;
}
```

### Notification Service

```java
@ApplicationScoped
public class NotificationService {
    
    @Inject
    NotificationRepository notificationRepository;
    
    @Inject
    RedisClient redis;
    
    @Inject
    WebSocketService websocketService;
    
    @Inject
    UserPreferenceService userPreferenceService;
    
    public void notifyCardAssigned(UUID cardId, UUID assigneeId, UUID assignedBy) {
        // Check user preferences
        if (!shouldNotify(assigneeId, NotificationType.CARD_ASSIGNED)) {
            return;
        }
        
        Card card = cardRepository.findById(cardId);
        User assigner = userRepository.findById(assignedBy);
        
        // Create notification
        Notification notification = new Notification();
        notification.setUserId(assigneeId);
        notification.setType(NotificationType.CARD_ASSIGNED);
        notification.setTitle("Card assigned to you");
        notification.setMessage(String.format(
            "%s assigned '%s' to you",
            assigner.getName(),
            card.getTitle()
        ));
        notification.setMetadata(Map.of(
            "cardId", cardId.toString(),
            "boardId", card.getBoardId().toString(),
            "assignedBy", assignedBy.toString()
        ));
        
        notificationRepository.persist(notification);
        
        // Send real-time notification
        websocketService.sendNotification(assigneeId, notification);
        
        // Queue email notification
        queueEmailNotification(notification);
    }
    
    public void notifyMention(UUID cardId, UUID mentionedUserId, UUID mentionedBy, String context) {
        if (!shouldNotify(mentionedUserId, NotificationType.CARD_MENTIONED)) {
            return;
        }
        
        Card card = cardRepository.findById(cardId);
        User mentioner = userRepository.findById(mentionedBy);
        
        Notification notification = new Notification();
        notification.setUserId(mentionedUserId);
        notification.setType(NotificationType.CARD_MENTIONED);
        notification.setTitle("You were mentioned");
        notification.setMessage(String.format(
            "%s mentioned you in '%s'",
            mentioner.getName(),
            card.getTitle()
        ));
        notification.setMetadata(Map.of(
            "cardId", cardId.toString(),
            "boardId", card.getBoardId().toString(),
            "mentionedBy", mentionedBy.toString(),
            "context", context
        ));
        
        notificationRepository.persist(notification);
        websocketService.sendNotification(mentionedUserId, notification);
        queueEmailNotification(notification);
    }
    
    private void queueEmailNotification(Notification notification) {
        redis.lpush("email_queue", toJson(notification));
    }
    
    private boolean shouldNotify(UUID userId, NotificationType type) {
        UserPreferences prefs = userPreferenceService.getPreferences(userId);
        return prefs.isNotificationEnabled(type);
    }
}
```

### Email Notification Worker

```java
@ApplicationScoped
public class EmailNotificationWorker {
    
    @Inject
    Mailer mailer;
    
    @Inject
    RedisClient redis;
    
    @Inject
    TemplateEngine templateEngine;
    
    @Scheduled(every = "5s")
    public void processEmailQueue() {
        String notificationJson = redis.rpop("email_queue");
        
        if (notificationJson == null) {
            return;
        }
        
        try {
            Notification notification = fromJson(notificationJson);
            sendEmail(notification);
        } catch (Exception e) {
            logger.error("Failed to send email notification", e);
            // Re-queue with retry count
            requeueWithRetry(notificationJson);
        }
    }
    
    private void sendEmail(Notification notification) {
        User user = userRepository.findById(notification.getUserId());
        
        String subject = notification.getTitle();
        String body = templateEngine.render(
            "email/" + notification.getType().getCode(),
            Map.of(
                "user", user,
                "notification", notification
            )
        );
        
        mailer.send(Mail.withHtml(
            user.getEmail(),
            subject,
            body
        ));
        
        logger.info("Email sent to {} for notification {}", 
                   user.getEmail(), notification.getId());
    }
}
```

### User Notification Preferences

```java
@Entity
public class UserNotificationPreferences {
    @Id
    private UUID userId;
    
    private boolean emailEnabled = true;
    private boolean inAppEnabled = true;
    private boolean pushEnabled = false;
    
    // Per-notification-type preferences
    @Type(JsonBinaryType.class)
    @Column(columnDefinition = "jsonb")
    private Map<String, Boolean> typePreferences = new HashMap<>();
    
    // Quiet hours
    private LocalTime quietHoursStart;
    private LocalTime quietHoursEnd;
    
    // Digest settings
    private boolean dailyDigest = false;
    private LocalTime digestTime;
}
```

### Notification Batching

```java
@ApplicationScoped
public class NotificationBatcher {
    
    private final Map<UUID, List<Notification>> batchBuffer = new ConcurrentHashMap<>();
    
    @Scheduled(every = "30s")
    public void flushBatches() {
        batchBuffer.forEach((userId, notifications) -> {
            if (notifications.size() > 1) {
                sendBatchedNotification(userId, notifications);
            } else {
                sendIndividualNotification(userId, notifications.get(0));
            }
        });
        
        batchBuffer.clear();
    }
    
    private void sendBatchedNotification(UUID userId, List<Notification> notifications) {
        String message = String.format(
            "You have %d new notifications",
            notifications.size()
        );
        
        websocketService.sendNotification(userId, new BatchNotification(
            message,
            notifications
        ));
    }
}
```

---

## Part 3: OpenShift Deployment Strategy

### Overview

This section outlines the deployment strategy for the kanban board application on Red Hat OpenShift.

### Deployment Architecture

```mermaid
graph TB
    subgraph OpenShift Cluster
        subgraph Frontend
            F1[Nginx Pod 1]
            F2[Nginx Pod 2]
        end
        
        subgraph Backend
            B1[Quarkus Pod 1]
            B2[Quarkus Pod 2]
            B3[Quarkus Pod 3]
        end
        
        subgraph Data Layer
            DB[(PostgreSQL)]
            REDIS[(Redis)]
            MINIO[MinIO]
        end
        
        subgraph Ingress
            ROUTE[OpenShift Route]
        end
    end
    
    ROUTE --> F1
    ROUTE --> F2
    F1 --> B1
    F1 --> B2
    F2 --> B2
    F2 --> B3
    B1 --> DB
    B2 --> DB
    B3 --> DB
    B1 --> REDIS
    B2 --> REDIS
    B3 --> REDIS
    B1 --> MINIO
    B2 --> MINIO
    B3 --> MINIO
```

### OpenShift Resources

#### 1. Namespace

```yaml
apiVersion: v1
kind: Namespace
metadata:
  name: kanban-board
  labels:
    app: kanban-board
```

#### 2. PostgreSQL Deployment

```yaml
apiVersion: apps/v1
kind: StatefulSet
metadata:
  name: postgresql
  namespace: kanban-board
spec:
  serviceName: postgresql
  replicas: 1
  selector:
    matchLabels:
      app: postgresql
  template:
    metadata:
      labels:
        app: postgresql
    spec:
      containers:
      - name: postgresql
        image: postgres:15
        ports:
        - containerPort: 5432
        env:
        - name: POSTGRES_DB
          value: kanban
        - name: POSTGRES_USER
          valueFrom:
            secretKeyRef:
              name: db-credentials
              key: username
        - name: POSTGRES_PASSWORD
          valueFrom:
            secretKeyRef:
              name: db-credentials
              key: password
        volumeMounts:
        - name: postgresql-data
          mountPath: /var/lib/postgresql/data
        resources:
          requests:
            memory: "2Gi"
            cpu: "1000m"
          limits:
            memory: "4Gi"
            cpu: "2000m"
  volumeClaimTemplates:
  - metadata:
      name: postgresql-data
    spec:
      accessModes: [ "ReadWriteOnce" ]
      resources:
        requests:
          storage: 50Gi
```

#### 3. Redis Deployment

```yaml
apiVersion: apps/v1
kind: StatefulSet
metadata:
  name: redis
  namespace: kanban-board
spec:
  serviceName: redis
  replicas: 1
  selector:
    matchLabels:
      app: redis
  template:
    metadata:
      labels:
        app: redis
    spec:
      containers:
      - name: redis
        image: redis:7-alpine
        ports:
        - containerPort: 6379
        volumeMounts:
        - name: redis-data
          mountPath: /data
        resources:
          requests:
            memory: "512Mi"
            cpu: "500m"
          limits:
            memory: "1Gi"
            cpu: "1000m"
  volumeClaimTemplates:
  - metadata:
      name: redis-data
    spec:
      accessModes: [ "ReadWriteOnce" ]
      resources:
        requests:
          storage: 10Gi
```

#### 4. MinIO Deployment

```yaml
apiVersion: apps/v1
kind: StatefulSet
metadata:
  name: minio
  namespace: kanban-board
spec:
  serviceName: minio
  replicas: 1
  selector:
    matchLabels:
      app: minio
  template:
    metadata:
      labels:
        app: minio
    spec:
      containers:
      - name: minio
        image: minio/minio:latest
        args:
        - server
        - /data
        - --console-address
        - ":9001"
        ports:
        - containerPort: 9000
        - containerPort: 9001
        env:
        - name: MINIO_ROOT_USER
          valueFrom:
            secretKeyRef:
              name: minio-credentials
              key: root-user
        - name: MINIO_ROOT_PASSWORD
          valueFrom:
            secretKeyRef:
              name: minio-credentials
              key: root-password
        volumeMounts:
        - name: minio-data
          mountPath: /data
        resources:
          requests:
            memory: "1Gi"
            cpu: "500m"
          limits:
            memory: "2Gi"
            cpu: "1000m"
  volumeClaimTemplates:
  - metadata:
      name: minio-data
    spec:
      accessModes: [ "ReadWriteOnce" ]
      resources:
        requests:
          storage: 100Gi
```

#### 5. Quarkus Backend Deployment

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: kanban-backend
  namespace: kanban-board
spec:
  replicas: 3
  selector:
    matchLabels:
      app: kanban-backend
  template:
    metadata:
      labels:
        app: kanban-backend
    spec:
      containers:
      - name: kanban-backend
        image: kanban-backend:latest
        ports:
        - containerPort: 8080
        env:
        - name: QUARKUS_DATASOURCE_JDBC_URL
          value: jdbc:postgresql://postgresql:5432/kanban
        - name: QUARKUS_DATASOURCE_USERNAME
          valueFrom:
            secretKeyRef:
              name: db-credentials
              key: username
        - name: QUARKUS_DATASOURCE_PASSWORD
          valueFrom:
            secretKeyRef:
              name: db-credentials
              key: password
        - name: QUARKUS_REDIS_HOSTS
          value: redis://redis:6379
        - name: MINIO_URL
          value: http://minio:9000
        livenessProbe:
          httpGet:
            path: /q/health/live
            port: 8080
          initialDelaySeconds: 30
          periodSeconds: 10
        readinessProbe:
          httpGet:
            path: /q/health/ready
            port: 8080
          initialDelaySeconds: 10
          periodSeconds: 5
        resources:
          requests:
            memory: "512Mi"
            cpu: "500m"
          limits:
            memory: "1Gi"
            cpu: "1000m"
```

#### 6. Frontend Deployment

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: kanban-frontend
  namespace: kanban-board
spec:
  replicas: 2
  selector:
    matchLabels:
      app: kanban-frontend
  template:
    metadata:
      labels:
        app: kanban-frontend
    spec:
      containers:
      - name: nginx
        image: kanban-frontend:latest
        ports:
        - containerPort: 80
        resources:
          requests:
            memory: "128Mi"
            cpu: "100m"
          limits:
            memory: "256Mi"
            cpu: "200m"
```

#### 7. Services

```yaml
---
apiVersion: v1
kind: Service
metadata:
  name: postgresql
  namespace: kanban-board
spec:
  selector:
    app: postgresql
  ports:
  - port: 5432
    targetPort: 5432
  clusterIP: None
---
apiVersion: v1
kind: Service
metadata:
  name: redis
  namespace: kanban-board
spec:
  selector:
    app: redis
  ports:
  - port: 6379
    targetPort: 6379
---
apiVersion: v1
kind: Service
metadata:
  name: minio
  namespace: kanban-board
spec:
  selector:
    app: minio
  ports:
  - name: api
    port: 9000
    targetPort: 9000
  - name: console
    port: 9001
    targetPort: 9001
---
apiVersion: v1
kind: Service
metadata:
  name: kanban-backend
  namespace: kanban-board
spec:
  selector:
    app: kanban-backend
  ports:
  - port: 8080
    targetPort: 8080
---
apiVersion: v1
kind: Service
metadata:
  name: kanban-frontend
  namespace: kanban-board
spec:
  selector:
    app: kanban-frontend
  ports:
  - port: 80
    targetPort: 80
```

#### 8. Routes

```yaml
apiVersion: route.openshift.io/v1
kind: Route
metadata:
  name: kanban-board
  namespace: kanban-board
spec:
  host: kanban.example.com
  to:
    kind: Service
    name: kanban-frontend
  port:
    targetPort: 80
  tls:
    termination: edge
    insecureEdgeTerminationPolicy: Redirect
```

### CI/CD Pipeline

#### Tekton Pipeline

```yaml
apiVersion: tekton.dev/v1beta1
kind: Pipeline
metadata:
  name: kanban-board-pipeline
  namespace: kanban-board
spec:
  params:
  - name: git-url
    type: string
  - name: git-revision
    type: string
    default: main
  
  workspaces:
  - name: shared-workspace
  
  tasks:
  - name: fetch-repository
    taskRef:
      name: git-clone
    workspaces:
    - name: output
      workspace: shared-workspace
    params:
    - name: url
      value: $(params.git-url)
    - name: revision
      value: $(params.git-revision)
  
  - name: build-backend
    taskRef:
      name: maven
    runAfter:
    - fetch-repository
    workspaces:
    - name: source
      workspace: shared-workspace
    params:
    - name: GOALS
      value: ["clean", "package", "-DskipTests"]
  
  - name: build-backend-image
    taskRef:
      name: buildah
    runAfter:
    - build-backend
    workspaces:
    - name: source
      workspace: shared-workspace
    params:
    - name: IMAGE
      value: image-registry.openshift-image-registry.svc:5000/kanban-board/backend:latest
  
  - name: build-frontend
    taskRef:
      name: npm
    runAfter:
    - fetch-repository
    workspaces:
    - name: source
      workspace: shared-workspace
    params:
    - name: ARGS
      value: ["install", "&&", "npm", "run", "build"]
  
  - name: build-frontend-image
    taskRef:
      name: buildah
    runAfter:
    - build-frontend
    workspaces:
    - name: source
      workspace: shared-workspace
    params:
    - name: IMAGE
      value: image-registry.openshift-image-registry.svc:5000/kanban-board/frontend:latest
  
  - name: deploy
    taskRef:
      name: openshift-client
    runAfter:
    - build-backend-image
    - build-frontend-image
    params:
    - name: SCRIPT
      value: |
        oc rollout restart deployment/kanban-backend -n kanban-board
        oc rollout restart deployment/kanban-frontend -n kanban-board
```

### Auto-Scaling

```yaml
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: kanban-backend-hpa
  namespace: kanban-board
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: kanban-backend
  minReplicas: 3
  maxReplicas: 10
  metrics:
  - type: Resource
    resource:
      name: cpu
      target:
        type: Utilization
        averageUtilization: 70
  - type: Resource
    resource:
      name: memory
      target:
        type: Utilization
        averageUtilization: 80
```

### Monitoring

```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: prometheus-config
  namespace: kanban-board
data:
  prometheus.yml: |
    global:
      scrape_interval: 15s
    
    scrape_configs:
    - job_name: 'kanban-backend'
      kubernetes_sd_configs:
      - role: pod
        namespaces:
          names:
          - kanban-board
      relabel_configs:
      - source_labels: [__meta_kubernetes_pod_label_app]
        action: keep
        regex: kanban-backend
      - source_labels: [__meta_kubernetes_pod_ip]
        target_label: __address__
        replacement: $1:8080
```

### Backup Strategy

```yaml
apiVersion: batch/v1
kind: CronJob
metadata:
  name: postgresql-backup
  namespace: kanban-board
spec:
  schedule: "0 2 * * *"  # Daily at 2 AM
  jobTemplate:
    spec:
      template:
        spec:
          containers:
          - name: backup
            image: postgres:15
            command:
            - /bin/sh
            - -c
            - |
              pg_dump -h postgresql -U $POSTGRES_USER $POSTGRES_DB | \
              gzip > /backup/backup-$(date +%Y%m%d-%H%M%S).sql.gz
            env:
            - name: POSTGRES_USER
              valueFrom:
                secretKeyRef:
                  name: db-credentials
                  key: username
            - name: POSTGRES_PASSWORD
              valueFrom:
                secretKeyRef:
                  name: db-credentials
                  key: password
            - name: POSTGRES_DB
              value: kanban
            volumeMounts:
            - name: backup-storage
              mountPath: /backup
          volumes:
          - name: backup-storage
            persistentVolumeClaim:
              claimName: backup-pvc
          restartPolicy: OnFailure
```

## Conclusion

This comprehensive plan covers:

**File Storage:**
- S3-compatible MinIO storage
- Secure presigned URL uploads
- Virus scanning and validation
- Storage quotas and management

**Notifications:**
- Multi-channel notification system
- Real-time and email delivery
- User preferences and batching
- Scalable queue-based processing

**Deployment:**
- Complete OpenShift deployment strategy
- StatefulSets for data persistence
- Horizontal pod autoscaling
- CI/CD with Tekton pipelines
- Monitoring and backup strategies

The implementation ensures enterprise-grade reliability, security, and scalability for the kanban board application.