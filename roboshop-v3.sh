#!/bin/bash


AMI_ID="ami-0055977a6e828a4f4"
ZONE_ID="Z0397555DN4IR1I79N9L"
DOMAIN_NAME="devopshunt.online"
R="\e[31m"
G="\e[32m"
Y="\e[33m"
N="\e[0m"

ALL_INSTANCES="mongodb redis rabbitmq catalogue shipping payment frontend"

### VALIDATION #####
if [ $# -lt 2 ] ; then
   echo -e "$R ERROR:: Atleast 2 arguements required $N"
   echo "USAGE: $0 [ create/delete] [instance1] [instance2...]"
   exit 1
fi

ACTION=$1
shift # First arguement will be executed and removed#

#if [ "$ACTION" != "create" ] && [ "$ACTION" != "delete"]; then #
   if [ "$ACTION" != "create" ] && [ "$ACTION" != "delete" ]; then
   echo -e "$R ERROR:: First arguement must be either create or delete $N"
   echo "USAGE: $0 [create/delete] [instance1] [instance2...]"
   exit 1
fi

## IF 'ALL' is passed,expand to full list (reverse for deleting) ##
if [ "$1" == "all"]; then
   if [ "$ACTION" == "create"]; then
      INSTANCES="ALL_INSTANCES"
   else
      INSTANCES=$(echo $ALL_INSTANCES | tr ' ' '\n' |tac |tr '\n' ' ')
   fi
else
      INSTANCES="$@"
fi              

#### aws ec2 describe instances --filters "Name=tag:Name,Value=INSTANCE NAME" "Name=instance-state-name,Values=running"


#### aws ec2 describe instances --filters "Name=tag:Name,Value=INSTANCE NAME" "Name=instance-state-name,Values=running" --query "Reservations[0].Instance[0].InstanceId" --output text #####

get_instance_id() {
    name=$1
    aws ec2 describe-instances --filters "Name=tag:Name,Values=roboshop-$name" "Name=instance-state-name,Values=running" --query "Reservations[0].Instances[0].InstanceId" --output text
}


for instance in "$@"
do
    INSTANCE_ID=$(get_instance_id "$instance")
    if [ "$ACTION" == "create" ]; then
       if [ "$INSTANCE_ID" == "None" ]; then
          echo -e "Launching Instance: roboshop-$instance"
          INSTANCE_ID=$(aws ec2 run-instances \
            --image-id "$AMI_ID" \
            --instance-type t3.micro \
            --security-groups roboshop-common \
            --tag-specifications "ResourceType=instance,Tags=[{Key=Name,Value=roboshop-$instance}]" \
            --query 'Instances[0].InstanceId' \
            --output text)
            echo -e "Launched Instance: $INSTANCE_ID"

    
    else
            echo "roboshop-$instance already running: $INSTANCE_ID"
        fi 

  ### UPDATE R53 RECORD #####        
        if [ $instance == "frontend" ] ; then
         IP=$(aws ec2 describe-instances --instance-ids $INSTANCE_ID \
           --query 'Reservations[*].Instances[*].PublicIpAddress' \
           --output text
         )
         R53_RECORD="$instance.$DOMAIN_NAME"
      else
        IP=$(aws ec2 describe-instances --instance-ids $INSTANCE_ID \
           --query 'Reservations[*].Instances[*].PrivateIpAddress' \
           --output text
         )
         R53_RECORD="$instance.$DOMAIN_NAME"  
      fi

      ### Updating R53 RECORD #######
      aws route53 change-resource-record-sets \
      --hosted-zone-id $ZONE_ID \
      --change-batch '

             {
                 "Comment": "Update A record to New IP",
                 "Changes": [
              {
                     "Action": "UPSERT",
                     "ResourceRecordSet": {
                          "Name": "'$R53_RECORD'",
                          "Type": "A",
                          "TTL": 1,
                          "ResourceRecords": [
                             {
                                 "Value": "'$IP'"
                             }
                        ]
                    }
                }
            ]
        }
    '

           echo -e "Updated R53 RECORD FOR: $instance"
else           
    if [ "$INSTANCE_ID" == "None" ]; then
       echo "$instance already destroyed, nothing to proceed ...."
    else 
       aws ec2 terminate-instances --instance-ids $INSTANCE_ID
       echo "Terminating Instance: $instance"
    fi  
fi                      
done 