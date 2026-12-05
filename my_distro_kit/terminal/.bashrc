export PATH="$HOME/.cargo/bin:$PATH"
# Custom Shortcut for Flash & SD Card Verification (Fixed Version)
checkdisk() {
    echo "=========================================="
    echo "   Available Storage Devices on Your System:"
    echo "=========================================="
    lsblk -o NAME,SIZE,TYPE,MOUNTPOINTS | grep -E "disk|part|mmcblk"
    echo "=========================================="
    
    # تم فصل الـ echo عن الـ read لحل مشكلة الـ coprocess نهائياً
    echo -n "Enter the device name to check (e.g., sdb or mmcblk0): "
    read dev_name
    
    # التأكد من أن المستخدم لم يدخل الهارد الأساسي بالخطأ لحماية النظام
    if [[ "$dev_name" == *"nvme"* ]]; then
        echo "⚠️  CRITICAL ERROR: Scanning the main system drive (NVMe) is blocked for safety!"
        return 1
    fi

    if [ -n "$dev_name" ] && [ -b "/dev/$dev_name" ]; then
        echo "🚀 Starting verification for /dev/$dev_name in read-only mode..."
        sudo badblocks -v "/dev/$dev_name"
    else
        echo "❌ Error: Device /dev/$dev_name not found. Please check 'lsblk' and try again."
    fi
}
. "$HOME/.cargo/env"
export ORACLE_HOME=/opt/oracle/instantclient_21_4
export LD_LIBRARY_PATH=$ORACLE_HOME:$LD_LIBRARY_PATH
export PATH=$ORACLE_HOME:$PATH
